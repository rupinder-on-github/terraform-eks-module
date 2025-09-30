# test-backends.tf
# Test backend services to validate NLB configuration before ingress controller

# Test application deployment (simulates what ingress pods will do)
resource "kubernetes_namespace" "test_backends" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name = "test-backends"
    labels = {
      purpose = "nlb-testing"
    }
  }
}

# Test HTTP service (simulates ingress pod HTTP backend)
resource "kubernetes_deployment" "test_http" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name      = "test-http-backend"
    namespace = kubernetes_namespace.test_backends[0].metadata[0].name
    labels = {
      app = "test-http-backend"
    }
  }

  spec {
    replicas = 2

    selector {
      match_labels = {
        app = "test-http-backend"
      }
    }

    template {
      metadata {
        labels = {
          app = "test-http-backend"
        }
      }

      spec {
        container {
          image = "nginx:alpine"
          name  = "nginx"
          
          port {
            container_port = 80
            name          = "http"
          }
          
          # Custom nginx config to return cluster info
          volume_mount {
            name       = "nginx-config"
            mount_path = "/etc/nginx/conf.d"
          }
          
          # Health check endpoint
          liveness_probe {
            http_get {
              path = "/health"
              port = 80
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }
          
          readiness_probe {
            http_get {
              path = "/health"
              port = 80
            }
            initial_delay_seconds = 5
            period_seconds        = 5
          }
        }
        
        volume {
          name = "nginx-config"
          config_map {
            name = kubernetes_config_map.test_http_config[0].metadata[0].name
          }
        }
      }
    }
  }
}

# Test HTTPS service (simulates ingress pod HTTPS backend)
resource "kubernetes_deployment" "test_https" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name      = "test-https-backend"
    namespace = kubernetes_namespace.test_backends[0].metadata[0].name
    labels = {
      app = "test-https-backend"
    }
  }

  spec {
    replicas = 2

    selector {
      match_labels = {
        app = "test-https-backend"
      }
    }

    template {
      metadata {
        labels = {
          app = "test-https-backend"
        }
      }

      spec {
        container {
          image = "nginx:alpine"
          name  = "nginx"
          
          port {
            container_port = 443
            name          = "https"
          }
          
          port {
            container_port = 80
            name          = "http"
          }
          
          # Mount SSL certificates and nginx config
          volume_mount {
            name       = "nginx-ssl-config"
            mount_path = "/etc/nginx/conf.d"
          }
          
          volume_mount {
            name       = "ssl-certs"
            mount_path = "/etc/nginx/ssl"
          }
          
          # Health check endpoint
          liveness_probe {
            http_get {
              path = "/health"
              port = 80
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }
          
          readiness_probe {
            http_get {
              path = "/health"
              port = 80
            }
            initial_delay_seconds = 5
            period_seconds        = 5
          }
        }
        
        volume {
          name = "nginx-ssl-config"
          config_map {
            name = kubernetes_config_map.test_https_config[0].metadata[0].name
          }
        }
        
        volume {
          name = "ssl-certs"
          secret {
            secret_name = kubernetes_secret.test_ssl_cert[0].metadata[0].name
          }
        }
      }
    }
  }
}

# ConfigMap for HTTP test service
resource "kubernetes_config_map" "test_http_config" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name      = "test-http-config"
    namespace = kubernetes_namespace.test_backends[0].metadata[0].name
  }

  data = {
    "default.conf" = <<-EOF
      server {
          listen 80;
          server_name _;
          
          location /health {
              access_log off;
              return 200 "healthy\n";
              add_header Content-Type text/plain;
          }
          
          location / {
              return 200 '<!DOCTYPE html>
<html>
<head><title>IPv4 HTTP Backend Test</title></head>
<body>
<h1>IPv4 Cluster - HTTP Backend</h1>
<p>Cluster: ${var.cluster_name}</p>
<p>Type: IPv4 Instance-based</p>
<p>TLS: Terminated at NLB</p>
<p>Time: $time_iso8601</p>
<p>Pod: $hostname</p>
</body>
</html>';
              add_header Content-Type text/html;
          }
      }
    EOF
  }
}

# ConfigMap for HTTPS test service
resource "kubernetes_config_map" "test_https_config" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name      = "test-https-config"
    namespace = kubernetes_namespace.test_backends[0].metadata[0].name
  }

  data = {
    "default.conf" = <<-EOF
      server {
          listen 80;
          listen 443 ssl;
          server_name _;
          
          ssl_certificate /etc/nginx/ssl/tls.crt;
          ssl_certificate_key /etc/nginx/ssl/tls.key;
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_ciphers HIGH:!aNULL:!MD5;
          
          location /health {
              access_log off;
              return 200 "healthy\n";
              add_header Content-Type text/plain;
          }
          
          location / {
              return 200 '<!DOCTYPE html>
<html>
<head><title>IPv6 HTTPS Backend Test</title></head>
<body>
<h1>IPv6 Cluster - HTTPS Backend</h1>
<p>Cluster: ${var.cluster_name}</p>
<p>Type: IPv6 IP-based</p>
<p>TLS: Terminated at Ingress</p>
<p>Protocol: $scheme</p>
<p>Time: $time_iso8601</p>
<p>Pod: $hostname</p>
</body>
</html>';
              add_header Content-Type text/html;
          }
      }
    EOF
  }
}

# Self-signed SSL certificate for testing (replace with real cert in production)
resource "kubernetes_secret" "test_ssl_cert" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name      = "test-ssl-cert"
    namespace = kubernetes_namespace.test_backends[0].metadata[0].name
  }

  type = "kubernetes.io/tls"

  data = {
    "tls.crt" = var.test_ssl_cert_pem
    "tls.key" = var.test_ssl_key_pem
  }
}

# HTTP Service for IPv4 testing
resource "kubernetes_service" "test_http" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name      = "test-http-service"
    namespace = kubernetes_namespace.test_backends[0].metadata[0].name
    annotations = {
      "service.beta.kubernetes.io/aws-load-balancer-type" = "nlb-ip"
    }
  }

  spec {
    selector = {
      app = kubernetes_deployment.test_http[0].metadata[0].labels.app
    }

    port {
      name        = "http"
      port        = 80
      target_port = 80
      protocol    = "TCP"
    }

    type = "LoadBalancer"
  }
}

# HTTPS Service for IPv6 testing
resource "kubernetes_service" "test_https" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name      = "test-https-service"
    namespace = kubernetes_namespace.test_backends[0].metadata[0].name
    annotations = {
      "service.beta.kubernetes.io/aws-load-balancer-type" = "nlb-ip"
      "service.beta.kubernetes.io/aws-load-balancer-scheme" = "internal"
    }
  }

  spec {
    selector = {
      app = kubernetes_deployment.test_https[0].metadata[0].labels.app
    }

    port {
      name        = "https"
      port        = 443
      target_port = 443
      protocol    = "TCP"
    }
    
    port {
      name        = "http"
      port        = 80
      target_port = 80
      protocol    = "TCP"
    }

    type = "LoadBalancer"
  }
}

# Data source to get service endpoint IPs for target group registration
data "kubernetes_service" "test_https_endpoints" {
  count = var.enable_nlb_testing ? 1 : 0
  
  metadata {
    name      = kubernetes_service.test_https[0].metadata[0].name
    namespace = kubernetes_service.test_https[0].metadata[0].namespace
  }
  
  depends_on = [kubernetes_service.test_https]
}
