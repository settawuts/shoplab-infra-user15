#!/usr/bin/env bash
# ShopLab shared helpers (Azure). ใช้โดย: source "$(dirname "$0")/../scripts/lib.sh"
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${LAB_ENV_FILE:-$REPO_ROOT/lab.env}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/shoplab}"
SSH_USER=azureuser
# shellcheck disable=SC2034  # ใช้ใน day2/run.sh
SSH_OPTS=(-i "$SSH_KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5)
export PATH="$HOME/.local/bin:$PATH"

log()  { printf '\033[1;34m[shoplab]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[ ok ]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; exit 1; }

confirm() {
  [[ "${ASSUME_YES:-0}" == 1 ]] && return 0
  read -r -p "$1 [y/N] " a; [[ "$a" =~ ^[Yy]$ ]]
}

require_cmd() { for c in "$@"; do command -v "$c" >/dev/null || die "ไม่พบคำสั่ง $c (รัน scripts/install-tools.sh)"; done; }

load_env() {
  [[ -f "$ENV_FILE" ]] || ENV_FILE="$REPO_ROOT/lab.env.example"   # ยังไม่มี lab.env → ใช้ค่าของคอร์ส
  set -a; # shellcheck disable=SC1090
  source "$ENV_FILE"; set +a
  for v in AZ_TENANT_ID AZ_SUBSCRIPTION_ID TFSTATE_ACCOUNT; do
    [[ -n "${!v:-}" && "${!v}" != CHANGE-ME ]] || die "ตั้งค่า $v ใน lab.env"
  done
  [[ "${LOGIN_ONLY:-0}" == 1 ]] && return 0
  # STUDENT_ID = ส่วนหน้า @ ของ account ที่ login (user07@irobiztraining.onmicrosoft.com → user07)
  local upn upn_lower
  upn=$(az account show --query user.name -o tsv 2>/dev/null) || die "ยังไม่ได้ login: รัน bash scripts/az-login.sh"
  # แปลงเป็นตัวพิมพ์เล็กแบบเข้ากันได้กับ bash 3.2 (macOS)
  upn_lower="$(printf '%s' "$upn" | tr '[:upper:]' '[:lower:]')"
  if [[ -z "${STUDENT_ID:-}" ]]; then STUDENT_ID="${upn_lower%%@*}"
  elif [[ "${upn_lower%%@*}" != "$STUDENT_ID" ]]; then warn "lab.env STUDENT_ID=$STUDENT_ID แต่ login เป็น $upn"; fi
  [[ "$STUDENT_ID" =~ ^user(0[1-9]|[12][0-9]|3[01])$ ]] || die "STUDENT_ID ต้องเป็น user01-user31 ตอนนี้คือ '$STUDENT_ID'"
  STUDENT_NUM=$((10#${STUDENT_ID#user}))
  ARM_TENANT_ID=$(az account show --query tenantId -o tsv)
  : "${AZ_LOCATION:=eastus}" "${TFSTATE_RG:=rg-shoplab-shared}"
  RESOURCE_GROUP="rg-shoplab-$STUDENT_ID"
  TFSTATE_CONTAINER="tfstate-$STUDENT_ID"
  export STUDENT_ID STUDENT_NUM RESOURCE_GROUP TFSTATE_CONTAINER AZ_LOCATION
  # Terraform azurerm ใช้ Azure CLI login + ค่าเหล่านี้
  export ARM_SUBSCRIPTION_ID="$AZ_SUBSCRIPTION_ID" ARM_TENANT_ID
  export TF_VAR_student_id="$STUDENT_ID" TF_VAR_student_num="$STUDENT_NUM"
  export TF_VAR_resource_group_name="$RESOURCE_GROUP" TF_VAR_location="$AZ_LOCATION"
  export TF_IN_AUTOMATION=1
}

check_az() {
  local who
  who=$(az account show --query user.name -o tsv 2>/dev/null) || die "ยังไม่ได้ login: รัน bash scripts/az-login.sh"
  [[ "$(az account show --query id -o tsv)" == "$AZ_SUBSCRIPTION_ID" ]] || az account set --subscription "$AZ_SUBSCRIPTION_ID"
  az group show -n "$RESOURCE_GROUP" --query name -o tsv >/dev/null 2>&1 \
    || die "เข้าถึง $RESOURCE_GROUP ไม่ได้: แจ้ง Admin ให้รัน admin/setup.sh"
  ok "Azure: $who → $RESOURCE_GROUP"
}

# Public IP ของ Codespace สำหรับเปิด SSH / k8s API เฉพาะเครื่องเรา
set_admin_cidr() {
  local ip
  ip=$(curl -fsS --max-time 5 https://api.ipify.org | tr -d '[:space:]') || die "หา public IP ไม่ได้"
  export TF_VAR_admin_cidr="$ip/32"
  ok "admin_cidr = $TF_VAR_admin_cidr"
}

ensure_ssh_key() {
  if [[ ! -f "$SSH_KEY" ]]; then
    mkdir -p "$(dirname "$SSH_KEY")"; chmod 700 "$(dirname "$SSH_KEY")"
    ssh-keygen -q -t ed25519 -N "" -C "shoplab-${STUDENT_ID}" -f "$SSH_KEY"
    ok "สร้าง SSH key $SSH_KEY"
  fi
  TF_VAR_ssh_public_key="$(cat "$SSH_KEY.pub")"; export TF_VAR_ssh_public_key
}

# tf_init <dir> <stack>: state = <TFSTATE_ACCOUNT>/tfstate-<id>/<stack>.tfstate (ล็อกด้วย blob lease)
tf_init() {
  local dir=$1 stack=$2
  log "terraform init ($stack) → $TFSTATE_CONTAINER/$stack.tfstate"
  terraform -chdir="$dir" init -input=false -reconfigure \
    -backend-config="resource_group_name=$TFSTATE_RG" \
    -backend-config="storage_account_name=$TFSTATE_ACCOUNT" \
    -backend-config="container_name=$TFSTATE_CONTAINER" \
    -backend-config="key=$stack.tfstate"
}

tf_quality() {
  local dir=$1
  terraform -chdir="$dir" fmt -check -recursive || die "terraform fmt ไม่ผ่าน: รัน terraform fmt -recursive"
  terraform -chdir="$dir" validate
  if command -v tflint >/dev/null; then (cd "$dir" && tflint --init >/dev/null && tflint) || warn "tflint มีข้อเสนอแนะ"; fi
}

# tf_apply <dir> [extra terraform args...]
tf_apply() {
  local dir=$1; shift
  terraform -chdir="$dir" plan -input=false -out=tfplan "$@"
  confirm "Apply plan นี้?" || die "ยกเลิก"
  terraform -chdir="$dir" apply -input=false tfplan
  rm -f "$dir/tfplan"
}

tf_destroy() {
  local dir=$1; shift
  confirm "Destroy ทุก resource ใน $(basename "$dir")?" || die "ยกเลิก"
  terraform -chdir="$dir" destroy -input=false -auto-approve "$@"
}

# wait_http <url> <pattern> [tries]
wait_http() {
  local url=$1 pat=$2 tries=${3:-40}
  for ((i=1; i<=tries; i++)); do
    if curl -fsS --max-time 5 "$url" 2>/dev/null | grep -q "$pat"; then ok "$url ตอบกลับแล้ว"; return 0; fi
    sleep 10
  done
  warn "$url ยังไม่ตอบ (ลองใหม่อีกครั้งภายหลัง)"; return 1
}

# แสดง resource ที่ยังค้างใน RG ของเรา (ไม่นับ managed identity ของ CI ที่ Admin สร้าง)
show_leftovers() {
  local out
  out=$(az resource list -g "$RESOURCE_GROUP" \
    --query "[?type!='Microsoft.ManagedIdentity/userAssignedIdentities'].[type,name]" -o tsv)
  if [[ -z "$out" ]]; then ok "$RESOURCE_GROUP ว่างแล้ว (ไม่มีค่าใช้จ่ายค้าง)"; else warn "resource ที่ยังค้างใน $RESOURCE_GROUP:"; echo "$out"; return 1; fi
}