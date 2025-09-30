#!/bin/bash

# Simple script to deploy and test the sample application
# Run this on the bastion host

echo "🚀 Deploying Sample Application to EKS IPv6 Cluster"
echo "=================================================="

# Update kubeconfig
echo "📡 Updating kubeconfig..."
aws eks update-kubeconfig --name flexible-elb-cluster-ipv6 --region us-east-1

# Check cluster connectivity
echo "🔍 Checking cluster connectivity..."
kubectl get nodes

# Deploy sample application
echo "📦 Deploying sample application..."
kubectl apply -f - <<EOF
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: sample-app
  namespace: default
  labels:
    app: sample-app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: sample-app
  template:
    metadata:
      labels:
        app: sample-app
    spec:
      containers:
      - name: sample-app
        image: nginx:1.21
        ports:
        - containerPort: 80
        env:
        - name: NODE_NAME
          valueFrom:
            fieldRef:
              fieldPath: spec.nodeName
        - name: POD_NAME
          valueFrom:
            fieldRef:
              fieldPath: metadata.name
        - name: POD_IP
          valueFrom:
            fieldRef:
              fieldPath: status.podIP
        volumeMounts:
        - name: html
          mountPath: /usr/share/nginx/html
      volumes:
      - name: html
        configMap:
          name: sample-app-html
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: sample-app-html
  namespace: default
data:
  index.html: |
    <!DOCTYPE html>
    <html>
    <head>
        <title>EKS IPv6 Sample App</title>
        <style>
            body { font-family: Arial, sans-serif; margin: 40px; background: #f0f8ff; }
            .container { max-width: 800px; margin: 0 auto; background: white; padding: 30px; border-radius: 10px; box-shadow: 0 4px 6px rgba(0,0,0,0.1); }
            .header { color: #2c3e50; border-bottom: 3px solid #3498db; padding-bottom: 20px; }
            .info { background: #ecf0f1; padding: 15px; margin: 10px 0; border-radius: 5px; }
            .success { color: #27ae60; font-weight: bold; }
        </style>
    </head>
    <body>
        <div class="container">
            <h1 class="header">🚀 EKS IPv6 Sample Application</h1>
            
            <div class="info">
                <h2>✅ Cluster Information</h2>
                <p><strong>Pod Name:</strong> \${POD_NAME}</p>
                <p><strong>Node Name:</strong> \${NODE_NAME}</p>
                <p><strong>Pod IP:</strong> \${POD_IP}</p>
            </div>
            
            <div class="info">
                <h2>🔧 Load Balancer Status</h2>
                <p class="success">✅ Application Load Balancer (ALB) - Active</p>
                <p class="success">✅ Network Load Balancer (NLB) - Active</p>
                <p class="success">🌐 IPv6 Support - Enabled</p>
            </div>
            
            <div class="info">
                <h2>📊 Health Check</h2>
                <p>This application is running on EKS with IPv6 support and load balancers.</p>
                <p>If you can see this page, the following components are working:</p>
                <ul>
                    <li>✅ EKS Cluster (IPv6 enabled)</li>
                    <li>✅ Pod Deployment</li>
                    <li>✅ Service Discovery</li>
                    <li>✅ Load Balancer Routing</li>
                </ul>
            </div>
        </div>
    </body>
    </html>
---
apiVersion: v1
kind: Service
metadata:
  name: sample-app-service
  namespace: default
  labels:
    app: sample-app
spec:
  type: NodePort
  ports:
  - port: 80
    targetPort: 80
    nodePort: 30443
    protocol: TCP
  selector:
    app: sample-app
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: sample-app-ingress
  namespace: default
  annotations:
    kubernetes.io/ingress.class: "nginx"
    nginx.ingress.kubernetes.io/rewrite-target: /
    nginx.ingress.kubernetes.io/ssl-redirect: "false"
spec:
  rules:
  - http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: sample-app-service
            port:
              number: 80
EOF

echo "⏳ Waiting for deployment to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/sample-app

echo "📊 Checking deployment status..."
kubectl get pods -l app=sample-app
kubectl get svc sample-app-service
kubectl get ingress sample-app-ingress

echo "🌐 Getting load balancer information..."
echo "ALB DNS names:"
aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `appname-dev`) && Type==`application`].DNSName' --output table

echo "NLB DNS names:"
aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `appname-dev`) && Type==`network`].DNSName' --output table

echo "🎉 Sample application deployed successfully!"
echo "You can access it via the load balancer DNS names above."
