# Day 2 · Part C ขั้น C.1: Bootstrap Argo CD ลง k3s ด้วย helm_release
# (Terraform ดูแล platform ส่วน Argo CD ดูแล app)
# TODO: resource "helm_release" "argocd"
#   name = "argocd", namespace = "argocd", create_namespace = true
#   repository = "https://argoproj.github.io/argo-helm", chart = "argo-cd", version = var.argocd_chart_version
#   timeout = 600, wait = true
#   values = [file("${path.module}/values-argocd.yaml")]
