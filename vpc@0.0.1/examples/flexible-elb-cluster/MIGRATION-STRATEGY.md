# Zero-Downtime Migration Strategy: IPv4 to IPv6 + TLS Termination Change

## Overview

This document outlines the strategy for migrating from:

- **Current**: IPv4 EKS cluster with NLB TLS termination (port 443 → HTTP backend)
- **Target**: IPv6 EKS cluster with Ingress TLS termination (port 443 → HTTPS backend)

## Challenge: Port 443 Conflict

**Problem**: NLB cannot have multiple target groups on the same port (443).

**Solution**: Use a staged migration approach with alternative ports for testing.

## Migration Architecture

### Current State (IPv4 + NLB TLS)

```
Internet → NLB:443 (TLS) → Target Group (HTTP:30443) → Instances → Ingress Pod (HTTP)
                ↓
            TLS Termination at NLB
```

### Target State (IPv6 + Ingress TLS)

```
Internet → NLB:443 (TCP) → Target Group (HTTPS:443) → Ingress Pod IPs (HTTPS)
                ↓
            TLS Termination at Ingress
```

## Migration Phases

### Phase 1: Infrastructure Setup

```bash
# Deploy IPv6 cluster alongside existing IPv4 cluster
terraform apply \
  -var="create_nlb=true" \
  -var="enable_ipv6=true" \
  -var="attach_existing_cluster_nodes=true" \
  -var="existing_cluster_name=your-existing-cluster" \
  -var="migration_active_target=ipv4" \
  -var="migration_tls_mode=nlb" \
  -var="enable_migration_testing=true"
```

**Result**: Both clusters running, NLB routing to IPv4 cluster with TLS termination.

### Phase 2: IPv6 Cluster Preparation

```bash
# SSH to bastion and setup IPv6 cluster
ssh -i ~/.ssh/flexible-elb-bastion-key ec2-user@BASTION_IP

# Install AWS Load Balancer Controller
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  --namespace kube-system \
  --set clusterName=flexible-elb-cluster

# Deploy application with HTTPS ingress
kubectl apply -f - <<EOF
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: app-ingress
  annotations:
    kubernetes.io/ingress.class: alb
    alb.ingress.kubernetes.io/scheme: internal
    alb.ingress.kubernetes.io/target-type: ip
    alb.ingress.kubernetes.io/listen-ports: '[{"HTTPS":443}]'
    alb.ingress.kubernetes.io/certificate-arn: arn:aws:acm:region:account:certificate/cert-id
spec:
  rules:
  - host: xyz.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: your-app
            port:
              number: 80
EOF
```

### Phase 3: Testing on Alternative Port

```bash
# Test IPv6 cluster via alternative port (8443)
curl -k https://your-nlb-dns:8443 -H "Host: xyz.local"

# Validate IPv6 connectivity
curl -k https://[ipv6-address]:8443 -H "Host: xyz.local"
```

**Ports during testing**:

- Port 443: IPv4 cluster (NLB TLS → HTTP backend)
- Port 8443: IPv6 cluster (TCP → HTTPS backend)
- Port 80: HTTP testing endpoint

### Phase 4: TLS Mode Migration

```bash
# Step 1: Switch to TCP mode while keeping IPv4 active
terraform apply \
  -var="migration_tls_mode=ingress" \
  -var="migration_active_target=ipv4"
```

⚠️ **CRITICAL**: This changes port 443 from TLS to TCP protocol, but still routes to IPv4.

```bash
# Step 2: Immediately switch to IPv6 target
terraform apply \
  -var="migration_active_target=ipv6"
```

**Result**: Port 443 now routes TCP traffic to IPv6 HTTPS backend.

### Phase 5: Validation & Monitoring

```bash
# Validate migration
curl -k https://xyz.local  # Should work via IPv6 cluster

# Monitor for 5 minutes
./migration-script.sh validate
```

### Phase 6: Cleanup (Optional)

```bash
# Remove testing ports and old resources
terraform apply \
  -var="enable_migration_testing=false" \
  -var="attach_existing_cluster_nodes=false"
```

## Rollback Strategy

### Immediate Rollback (within Phase 4)

```bash
# Rollback to IPv4 (TLS mode already changed)
terraform apply \
  -var="migration_active_target=ipv4" \
  -var="migration_tls_mode=ingress"
```

### Full Rollback (restore original state)

```bash
# Restore original NLB TLS termination + IPv4
terraform apply \
  -var="migration_active_target=ipv4" \
  -var="migration_tls_mode=nlb"
```

## Key Configuration Variables

```hcl
# Migration Control
migration_active_target = "ipv4"  # or "ipv6"
migration_tls_mode     = "nlb"    # or "ingress"

# Testing
enable_migration_testing = true
alternative_https_port   = 8443

# TLS Certificates
ssl_certificate_arn = "arn:aws:acm:region:account:certificate/your-cert"

# DNS
domain_name         = "xyz.local"
create_route53_record = true
```

## Target Group Configuration

| Target Group   | Type     | Port  | Protocol | Backend | TLS Mode |
| -------------- | -------- | ----- | -------- | ------- | -------- |
| IPv4 HTTP      | Instance | 30443 | TCP      | HTTP    | NLB      |
| IPv6 HTTPS     | IP       | 443   | TCP      | HTTPS   | Ingress  |
| Migration Test | IP       | 80    | TCP      | HTTP    | None     |

## DNS and Load Balancer

- **Domain**: xyz.local → NLB DNS name
- **IPv4 Record**: A record pointing to NLB
- **IPv6 Record**: AAAA record pointing to NLB (dual-stack)
- **Port 443**: Primary traffic (switches between target groups)
- **Port 8443**: Testing traffic during migration
- **Port 80**: HTTP testing endpoint

## Monitoring and Validation

### Health Checks

- IPv4 Target Group: HTTP health check on NodePort
- IPv6 Target Group: TCP health check on port 443
- Migration Test: HTTP health check on port 80

### Key Metrics to Monitor

- Target group healthy host count
- Request latency
- Error rates (4xx, 5xx)
- Connection counts
- DNS resolution times

### Validation Commands

```bash
# Test current active endpoint
curl -v https://xyz.local

# Test specific target groups
curl -v https://nlb-dns:443  # Active target
curl -v https://nlb-dns:8443 # Testing target
curl -v http://nlb-dns:80    # HTTP testing

# Check target group health
aws elbv2 describe-target-health --target-group-arn TARGET_GROUP_ARN
```

## Risk Mitigation

1. **Gradual Migration**: Test on alternative ports before switching port 443
2. **Quick Rollback**: Single terraform apply to revert
3. **Health Monitoring**: Continuous health checks during migration
4. **DNS TTL**: Keep DNS TTL low (60s) for faster failover
5. **Parallel Testing**: Validate IPv6 cluster before migration

## Success Criteria

- [ ] IPv6 cluster healthy with all nodes ready
- [ ] Applications deployed and responding on IPv6 cluster
- [ ] HTTPS certificates configured for ingress TLS termination
- [ ] Target group health checks passing
- [ ] End-to-end connectivity test successful
- [ ] Performance metrics within acceptable range
- [ ] Rollback procedure tested and verified

## Timeline Estimate

- **Phase 1**: 15-20 minutes (cluster deployment)
- **Phase 2**: 10-15 minutes (application deployment)
- **Phase 3**: 5-10 minutes (testing)
- **Phase 4**: 2-3 minutes (migration)
- **Phase 5**: 5-10 minutes (validation)
- **Phase 6**: 5 minutes (cleanup)

**Total**: ~45-60 minutes with built-in safety checks and validation.
