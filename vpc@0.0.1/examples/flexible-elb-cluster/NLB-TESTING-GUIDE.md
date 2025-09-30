# NLB Testing Guide - Before Ingress Controller

## Problem Statement

You want to test your Network Load Balancer configuration **before** installing the ingress controller, since the ingress controller creates the actual ingress pods that serve as backends.

## Solution: Mock Backend Services

I've created **mock backend services** that simulate exactly what ingress pods will do, allowing you to test the complete NLB setup before installing the real ingress controller.

## Testing Architecture

### Mock Services Created

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────────┐
│   Network LB    │────│  Target Groups   │────│   Mock Backends     │
│                 │    │                  │    │                     │
│ Port 443 (TLS)  │────│ IPv4: HTTP:30443 │────│ HTTP Pods (nginx)   │
│ Port 8443 (TCP) │────│ IPv6: HTTPS:443  │────│ HTTPS Pods (nginx)  │
│ Port 80 (TCP)   │────│ Test: HTTP:80    │────│ HTTP Test Pods      │
└─────────────────┘    └──────────────────┘    └─────────────────────┘
```

### What Mock Services Simulate

1. **HTTP Backend**: Simulates current IPv4 cluster with NodePort
2. **HTTPS Backend**: Simulates future IPv6 cluster with ingress TLS termination
3. **Different Responses**: Each service returns cluster-specific information

## Step-by-Step Testing Process

### Step 1: Deploy Mock Backends

```bash
cd /Users/rupindersingh/terraform_modules/vpc@0.0.1/examples/flexible-elb-cluster

# Enable NLB testing
terraform apply \
  -var="enable_nlb_testing=true" \
  -var="create_nlb=true" \
  -var="enable_migration_testing=true" \
  -auto-approve
```

### Step 2: Test NLB Connectivity

```bash
# Make script executable
chmod +x test-nlb-setup.sh

# Run complete test suite
./test-nlb-setup.sh full-test
```

### Step 3: Manual Testing

```bash
# Get NLB DNS name
NLB_DNS=$(terraform output -raw nlb_dns_name)

# Test HTTP backend (simulates current IPv4 cluster)
curl -H "Host: xyz.local" "http://$NLB_DNS:80"
# Expected: "IPv4 Cluster - HTTP Backend" page

# Test HTTPS backend (simulates future IPv6 cluster)
curl -k -H "Host: xyz.local" "https://$NLB_DNS:8443"
# Expected: "IPv6 Cluster - HTTPS Backend" page

# Test primary port 443 (current active target)
curl -H "Host: xyz.local" "https://$NLB_DNS:443"
# Expected: Response from currently active target group
```

### Step 4: Validate Target Group Health

```bash
# Check target group health
./test-nlb-setup.sh health

# Or manually:
aws elbv2 describe-target-health \
  --target-group-arn $(terraform output -raw ipv4_target_group_arn) \
  --region us-east-2

aws elbv2 describe-target-health \
  --target-group-arn $(terraform output -raw ipv6_target_group_arn) \
  --region us-east-2
```

## What Each Test Validates

### HTTP Backend Test (Port 80)

```bash
curl -H "Host: xyz.local" "http://$NLB_DNS:80"
```

**Validates**:

- ✅ NLB can route TCP traffic to IP targets
- ✅ Pod IPs are correctly registered in target group
- ✅ Health checks are working
- ✅ Load balancing across multiple pods

### HTTPS Backend Test (Port 8443)

```bash
curl -k -H "Host: xyz.local" "https://$NLB_DNS:8443"
```

**Validates**:

- ✅ NLB TCP passthrough to HTTPS backends
- ✅ TLS termination at pod level (ingress simulation)
- ✅ IPv6 target group configuration
- ✅ SSL certificate handling

### Primary Port Test (Port 443)

```bash
curl -H "Host: xyz.local" "https://$NLB_DNS:443"
```

**Validates**:

- ✅ Current active target group routing
- ✅ TLS termination mode (NLB vs TCP passthrough)
- ✅ Production traffic path

## Mock Backend Details

### HTTP Mock Backend

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: test-http-backend
spec:
  replicas: 2
  template:
    spec:
      containers:
        - name: nginx
          image: nginx:alpine
          ports:
            - containerPort: 80
```

**Simulates**: What your current ingress pods do (HTTP backend after NLB TLS termination)

### HTTPS Mock Backend

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: test-https-backend
spec:
  replicas: 2
  template:
    spec:
      containers:
        - name: nginx
          image: nginx:alpine
          ports:
            - containerPort: 443
            - containerPort: 80
```

**Simulates**: What your future ingress pods will do (HTTPS backend with ingress TLS termination)

## Expected Test Results

### Successful Test Output

```bash
$ ./test-nlb-setup.sh full-test

[INFO] Generating self-signed SSL certificate for testing...
[SUCCESS] SSL certificate generated at ./test-certs/

[INFO] Deploying test backend services...
[SUCCESS] Test backends deployed

[INFO] Testing NLB connectivity...
[SUCCESS] ✅ HTTP endpoint working
[SUCCESS] ✅ HTTPS endpoint working
[SUCCESS] ✅ Port 443 working (IPv4 HTTP backend)

[INFO] Checking target group health...
IPv4 Target Group Health:
|  Target ID  |  State  |    Description    |
|-------------|---------|-------------------|
| 10.2.1.100  | healthy | Health checks passed |
| 10.2.1.101  | healthy | Health checks passed |

IPv6 Target Group Health:
|  Target ID  |  State  |    Description    |
|-------------|---------|-------------------|
| 10.2.2.100  | healthy | Health checks passed |
| 10.2.2.101  | healthy | Health checks passed |
```

## Migration Testing Workflow

### 1. Test Current State (IPv4 + NLB TLS)

```bash
# Should return IPv4 backend response
curl -H "Host: xyz.local" "https://$NLB_DNS:443"
```

### 2. Test Future State (IPv6 + Ingress TLS)

```bash
# Should return IPv6 backend response
curl -k -H "Host: xyz.local" "https://$NLB_DNS:8443"
```

### 3. Simulate Migration

```bash
# Switch to IPv6 target
terraform apply -var="migration_active_target=ipv6" -var="migration_tls_mode=ingress"

# Test primary port now routes to IPv6
curl -k -H "Host: xyz.local" "https://$NLB_DNS:443"
# Should return IPv6 backend response
```

### 4. Rollback Test

```bash
# Rollback to IPv4
terraform apply -var="migration_active_target=ipv4" -var="migration_tls_mode=nlb"

# Verify rollback worked
curl -H "Host: xyz.local" "https://$NLB_DNS:443"
# Should return IPv4 backend response
```

## Cleanup After Testing

```bash
# Remove mock backends
./test-nlb-setup.sh cleanup

# Or manually
terraform apply -var="enable_nlb_testing=false" -auto-approve
```

## Next Steps After Successful Testing

1. **✅ NLB Configuration Validated**: Target groups, listeners, health checks working
2. **✅ Migration Logic Tested**: Traffic switching and rollback verified
3. **🚀 Ready for Real Ingress Controller**: Deploy via ArgoCD or Helm
4. **🔄 Real Migration**: Use same migration commands with real ingress controller

## Key Benefits

- 🧪 **Test Everything First**: Validate NLB setup before real deployment
- 🔄 **Simulate Real Behavior**: Mock services behave like real ingress pods
- ⚡ **Fast Iteration**: Quick testing cycles without full ingress setup
- 🛡️ **Risk Reduction**: Catch issues before production migration
- 📊 **Performance Baseline**: Establish baseline metrics before migration

This approach lets you **validate your entire NLB and migration strategy** without needing the ingress controller first!
