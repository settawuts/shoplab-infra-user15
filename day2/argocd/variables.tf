variable "kubeconfig" {
  description = "path ของ kubeconfig ที่ day2/run.sh ดึงมาจาก k3s"
  type        = string
}

variable "argocd_chart_version" {
  description = "เวอร์ชัน chart argo-cd (ตรวจด้วย: helm search repo argo/argo-cd --versions)"
  type        = string
  default     = "7.7.0"
}
