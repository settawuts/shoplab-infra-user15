#!/usr/bin/env bash
# Day 3 pipeline: Terraform (provision) → Ansible (configure) → smoke test
# ใช้: bash day3/run.sh <step>
#   provision    terraform apply (web + db Standard_D2s_v3)
#   inventory    แสดงกลุ่มจาก dynamic inventory + ping
#   configure    ansible-playbook site.yml
#   idempotency  รัน playbook ซ้ำ ต้องได้ changed=0
#   all          provision → wait → configure → smoke test
#   destroy      terraform destroy (เหมือน cleanup.sh)
source "$(dirname "$0")/../scripts/lib.sh"
D="$(cd "$(dirname "$0")" && pwd)"
A="$D/ansible"
load_env
export ANSIBLE_CONFIG="$A/ansible.cfg"
VAULT=(--vault-password-file "$HOME/.shoplab-vault-pass")
[[ -f "$A/inventory/shoplab.azure_rm.yml" ]] || die "ยังไม่ได้รัน day3/setup.sh"

provision() { set_admin_cidr; ensure_ssh_key; tf_quality "$D/terraform"; tf_apply "$D/terraform"; }
inventory() {
  (cd "$A" && ansible-inventory --graph)
  (cd "$A" && ansible all -m ansible.builtin.wait_for_connection -a "timeout=300")
  (cd "$A" && ansible all -m ansible.builtin.ping)
}
configure() { (cd "$A" && ansible-lint site.yml || warn "ansible-lint มีข้อเสนอแนะ"); (cd "$A" && ansible-playbook site.yml "${VAULT[@]}"); }
idempotency() {
  local out
  out=$(cd "$A" && ansible-playbook site.yml "${VAULT[@]}" | tee /dev/stderr)
  if grep -E 'changed=[1-9]' <<<"$out" >/dev/null; then warn "ยังมี task ที่ changed: แก้ให้ idempotent"; return 1; fi
  ok "Checkpoint: รอบสอง changed=0"
}
smoke() {
  local url; url=$(terraform -chdir="$D/terraform" output -raw backoffice_url)
  wait_http "${url}healthz" "db=ok" 6 && ok "Backoffice: $url"
}

case "${1:-}" in
  provision) provision ;;
  inventory) inventory ;;
  configure) configure ;;
  idempotency) idempotency ;;
  all) ASSUME_YES=1; provision; inventory; configure; smoke ;;
  destroy) set_admin_cidr; ensure_ssh_key; tf_destroy "$D/terraform"; show_leftovers ;;
  *) die "usage: $0 provision|inventory|configure|idempotency|all|destroy" ;;
esac
