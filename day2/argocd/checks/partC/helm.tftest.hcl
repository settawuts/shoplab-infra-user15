# ตรวจ Part C ขั้น C.1 แบบ mock: terraform -chdir=day2/argocd test -test-directory=checks/partC
mock_provider "helm" {}
variables {
  kubeconfig = "/dev/null"
}
run "argocd" {
  command = plan
  assert {
    condition     = helm_release.argocd.chart == "argo-cd" && helm_release.argocd.repository == "https://argoproj.github.io/argo-helm"
    error_message = "chart ต้องเป็น argo-cd จาก https://argoproj.github.io/argo-helm"
  }
  assert {
    condition     = helm_release.argocd.namespace == "argocd" && helm_release.argocd.create_namespace
    error_message = "namespace = argocd และ create_namespace = true"
  }
  assert {
    condition     = helm_release.argocd.version == var.argocd_chart_version
    error_message = "version ต้องมาจาก var.argocd_chart_version"
  }
  assert {
    condition     = length(helm_release.argocd.values) == 1
    error_message = "values = [file(\"${path.module}/values-argocd.yaml\")]"
  }
}
