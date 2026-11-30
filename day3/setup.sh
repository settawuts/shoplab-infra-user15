#!/usr/bin/env bash
# Day 3 setup: collections, dynamic inventory ของเรา, SSH key, Vault (รหัส DB สุ่ม), init state
source "$(dirname "$0")/../scripts/lib.sh"
D="$(cd "$(dirname "$0")" && pwd)"
A="$D/ansible"
load_env
require_cmd terraform ansible ansible-playbook ansible-inventory
check_az
ensure_ssh_key

ansible-galaxy collection install -r "$A/requirements.yml"

sed -e "s/__RESOURCE_GROUP__/$RESOURCE_GROUP/" \
  "$A/inventory/shoplab.azure_rm.yml.tpl" > "$A/inventory/shoplab.azure_rm.yml"
ok "สร้าง inventory/shoplab.azure_rm.yml (เฉพาะ VM ใน $RESOURCE_GROUP)"

VAULT_PASS_FILE="$HOME/.shoplab-vault-pass"
if [[ ! -f "$VAULT_PASS_FILE" ]]; then
  umask 077; openssl rand -base64 24 > "$VAULT_PASS_FILE"
  ok "สร้าง vault password ที่ $VAULT_PASS_FILE (ห้าม commit)"
fi
if [[ ! -f "$A/group_vars/all/vault.yml" ]]; then
  printf -- "---\nvault_shop_db_password: %s\n" "$(openssl rand -hex 16)" > "$A/group_vars/all/vault.yml"
  ansible-vault encrypt --vault-password-file "$VAULT_PASS_FILE" "$A/group_vars/all/vault.yml"
  ok "เข้ารหัส group_vars/all/vault.yml แล้ว (ดูด้วย ansible-vault view)"
fi

tf_init "$D/terraform" day3-backoffice
ok "Day 3 พร้อม: bash day3/run.sh all"
