#!/usr/bin/env bash
# Day 2 cleanup: ลบ Argo CD → k3s + DNS (VM k3s D2s_v3 คือค่าใช้จ่ายหลักของคอร์ส ต้องลบทุกคน)
source "$(dirname "$0")/../scripts/lib.sh"
D="$(cd "$(dirname "$0")" && pwd)"
[[ "${1:-}" == "-y" ]] && ASSUME_YES=1
load_env
export TF_VAR_lab_domain="$LAB_DOMAIN" TF_VAR_cloudflare_zone_id="$CLOUDFLARE_ZONE_ID"
KCFG="$HOME/.kube/shoplab-$STUDENT_ID.yaml"
set_admin_cidr; ensure_ssh_key

if terraform -chdir="$D/argocd" state list 2>/dev/null | grep -q helm_release; then
  if [[ -f "$KCFG" ]] && KUBECONFIG="$KCFG" kubectl get ns argocd --request-timeout=10s >/dev/null 2>&1; then
    TF_VAR_kubeconfig="$KCFG" tf_destroy "$D/argocd"
  else
    warn "cluster ไม่อยู่แล้ว: ลบ helm_release ออกจาก state"
    terraform -chdir="$D/argocd" state rm helm_release.argocd
  fi
fi
tf_destroy "$D/envs/dev" -var-file=phase-b-k3s.tfvars
rm -f "$KCFG"
show_leftovers
