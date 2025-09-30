# sample-app.tf
# Sample application demonstrating both ELB approaches

# Sample application deployment (optional)
resource "kubernetes_namespace" "sample_app" {
  count = var.enable_sample_app ? 1 : 0
  
  metadata {
    name = "sample-app"
    labels = {
      name = "sample-app"
    }
  }
}

resource "kubernetes_deployment" "sample_app" {
  count = var.enable_sample_app ? 1 : 0
  
  metadata {
    name      = "sample-app"
    namespace = kubernetes_namespace.sample_app[0].metadata[0].name
    labels = {
      app = "sample-app"
    }
  }

  spec {
    replicas = 3

    selector {
      match_labels = {
        app = "sample-app"
      }
    }

    template {
      metadata {
        labels = {
          app = "sample-app"
        }
      }

      spec {
        container {
          image = "nginx:alpine"
          name  = "nginx"
          
          port {
            container_port = 80
          }
          
          # Custom index page showing the approach being used
          volume_mount {
            mount_path = "/usr/share/nginx/html"
            name       = "custom-html"
          }
        }
        
        volume {
          name = "custom-html"
          config_map {
            name = kubernetes_config_map.sample_app[0].metadata[0].name
          }
        }
      }
    }
  }
}

# ConfigMap with custom HTML
resource "kubernetes_config_map" "sample_app" {
  count = var.enable_sample_app ? 1 : 0
  
  metadata {
    name      = "sample-app-html"
    namespace = kubernetes_namespace.sample_app[0].metadata[0].name
  }

  data = {
    "index.html" = <<-EOF
      <!DOCTYPE html>
      <html>
      <head>
          <title>EKS Flexible ELB Test</title>
          <style>
              body { font-family: Arial, sans-serif; margin: 40px; background: #f5f5f5; }
              .container { background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
              .approach { padding: 20px; margin: 20px 0; border-left: 4px solid #007cba; background: #f8f9fa; }
              .current { border-left-color: #28a745; background: #d4edda; }
              h1 { color: #333; }
              h2 { color: #007cba; }
              .status { padding: 10px; background: #007cba; color: white; border-radius: 4px; }
          </style>
      </head>
      <body>
          <div class="container">
              <h1>🚀 EKS Flexible ELB Test Application</h1>
              <div class="status">✅ Application is running successfully!</div>
              
              <div class="approach ${var.use_nodeport_approach ? "current" : ""}">
                  <h2>📊 Existing Approach (NodePort)</h2>
                  <p><strong>Flow:</strong> ALB → NodePort ${var.existing_nodeport} → Ingress Pod → Service → Application</p>
                  <p><strong>Status:</strong> ${var.use_nodeport_approach ? "🟢 ACTIVE" : "🔴 INACTIVE"}</p>
              </div>
              
              <div class="approach ${!var.use_nodeport_approach ? "current" : ""}">
                  <h2>🆕 New Approach (Direct Ingress)</h2>
                  <p><strong>Flow:</strong> ALB → Ingress Pod → Service → Application</p>
                  <p><strong>Status:</strong> ${!var.use_nodeport_approach ? "🟢 ACTIVE" : "🔴 INACTIVE"}</p>
              </div>
              
              <hr>
              <p><strong>Cluster:</strong> ${module.eks.cluster_name}</p>
              <p><strong>Region:</strong> ${var.aws_region}</p>
              <p><strong>Timestamp:</strong> <span id="timestamp"></span></p>
          </div>
          
          <script>
              document.getElementById('timestamp').textContent = new Date().toLocaleString();
          </script>
      </body>
      </html>
    EOF
  }
}

# Service for sample application
resource "kubernetes_service" "sample_app" {
  count = var.enable_sample_app ? 1 : 0
  
  metadata {
    name      = "sample-app-service"
    namespace = kubernetes_namespace.sample_app[0].metadata[0].name
  }

  spec {
    selector = {
      app = "sample-app"
    }

    port {
      port        = 80
      target_port = 80
      protocol    = "TCP"
    }

    type = "ClusterIP"
  }
}

# Ingress for New Approach (managed by AWS Load Balancer Controller)
resource "kubernetes_ingress_v1" "sample_app_new" {
  count = var.enable_sample_app && !var.use_nodeport_approach ? 1 : 0
  
  metadata {
    name      = "sample-app-ingress-new"
    namespace = kubernetes_namespace.sample_app[0].metadata[0].name
    annotations = {
      "kubernetes.io/ingress.class"                    = "alb"
      "alb.ingress.kubernetes.io/scheme"               = "internet-facing"
      "alb.ingress.kubernetes.io/target-type"          = "ip"
      "alb.ingress.kubernetes.io/load-balancer-name"   = "sample-app-new-approach"
      "alb.ingress.kubernetes.io/healthcheck-path"     = "/"
    }
  }

  spec {
    rule {
      http {
        path {
          path      = "/"
          path_type = "Prefix"
          backend {
            service {
              name = kubernetes_service.sample_app[0].metadata[0].name
              port {
                number = 80
              }
            }
          }
        }
      }
    }
  }
}

# Service for Existing Approach (NodePort)
resource "kubernetes_service" "sample_app_nodeport" {
  count = var.enable_sample_app && var.use_nodeport_approach ? 1 : 0
  
  metadata {
    name      = "sample-app-nodeport"
    namespace = kubernetes_namespace.sample_app[0].metadata[0].name
  }

  spec {
    selector = {
      app = "sample-app"
    }

    port {
      port        = 80
      target_port = 80
      node_port   = var.existing_nodeport
      protocol    = "TCP"
    }

    type = "NodePort"
  }
}
