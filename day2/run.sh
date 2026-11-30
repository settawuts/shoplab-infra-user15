#!/usr/bin/env bash
# Day 2 run
#   web       ช่วงเช้า: envs/dev = web VM + DNS Cloudflare
#   prod-plan แสดง plan ของ envs/prod (ไม่ apply)
#   k3s       ช่วงบ่าย: ลบ web VM, สร้าง k3s + Argo CD + root app (GitOps)
#   status    สถานะ Argo CD / ShopLab
source "$(dirname "$0")/../scripts/lib.sh"
D="$(cd "$(dirname "$0")" && pwd)"
DEV="$D/envs/dev"
load_env
export TF_VAR_lab_domain="$LAB_DOMAIN" TF_VAR_cloudflare_zone_id="$CLOUDFLARE_ZONE_ID"
KCFG="$HOME/.kube/shoplab-$STUDENT_ID.yaml"

fetch_kubeconfig() {
  local ip
  ip=$(terraform -chdir="$DEV" output -raw k3s_public_ip)
  log "รอ k3s บน $ip พร้อม (ประมาณ 1-2 นาที)"
  for _ in $(seq 1 40); do
    ssh "${SSH_OPTS[@]}" "$SSH_USER@$ip" 'test -f /etc/rancher/k3s/k3s.yaml' 2>/dev/null && break
    sleep 10
  done
  mkdir -p "$(dirname "$KCFG")"
  ssh "${SSH_OPTS[@]}" "$SSH_USER@$ip" 'cat /etc/rancher/k3s/k3s.yaml' | sed "s/127.0.0.1/$ip/" > "$KCFG"
  chmod 600 "$KCFG"
  export KUBECONFIG="$KCFG"
  kubectl wait --for=condition=Ready node --all --timeout=300s
  ok "kubeconfig: export KUBECONFIG=$KCFG"
}

case "${1:-}" in
  web)
    set_admin_cidr; ensure_ssh_key
    tf_quality "$DEV"
    tf_apply "$DEV" -var-file=phase-a-web.tfvars
    terraform -chdir="$DEV" output urls
    url=$(terraform -chdir="$DEV" output -json urls | jq -r '.storefront')
    wait_http "$url" "ShopLab · $STUDENT_ID" 30 || warn "ถ้าเจอ 52x ให้ตรวจว่า Cloudflare SSL mode = Flexible" ;;
  prod-plan)
    set_admin_cidr; ensure_ssh_key
    terraform -chdir="$D/envs/prod" validate
    terraform -chdir="$D/envs/prod" plan -input=false -lock=false -var-file=prod.tfvars
    warn "prod เป็น plan-only ในคอร์สนี้: อย่า apply" ;;
  k3s)
    set_admin_cidr; ensure_ssh_key
    tf_apply "$DEV" -var-file=phase-b-k3s.tfvars
    fetch_kubeconfig
    TF_VAR_kubeconfig="$KCFG" tf_apply "$D/argocd"
    log "สร้าง root app ชี้ไปที่ $GITOPS_REPO_URL"
    curl -fsSL "$(echo "$GITOPS_REPO_URL" | sed -E 's#https://github.com/([^/]+)/([^/.]+)(\.git)?#https://raw.githubusercontent.com/\1/\2/HEAD/bootstrap/root-app.yaml#')" \
      | sed "s#__GITOPS_REPO_URL__#$GITOPS_REPO_URL#g" | kubectl apply -f -
    "$0" status ;;
  status)
    export KUBECONFIG="$KCFG"
    kubectl -n argocd get applications 2>/dev/null || true
    kubectl get pods -n shop-dev 2>/dev/null || true
    echo
    echo "Argo CD UI :  kubectl -n argocd port-forward svc/argocd-server 8080:80"
    echo "admin pass :  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
    terraform -chdir="$DEV" output urls ;;
  *) die "usage: $0 web|prod-plan|k3s|status" ;;
esac
