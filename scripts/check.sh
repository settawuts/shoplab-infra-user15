#!/usr/bin/env bash
# ตรวจงานที่เขียนเองทีละ Part (mock: ไม่สร้างของจริง ไม่เสียเงิน ไม่ต้อง login Azure)
#   bash scripts/check.sh <day> <part>     เช่น  bash scripts/check.sh 1 B
#   bash scripts/check.sh list             ดูว่า Part ไหนตรวจอะไร
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
G=$'\e[32m'; R=$'\e[31m'; B=$'\e[1m'; N=$'\e[0m'
pass() { echo "${G}✔ ผ่าน: Day $1 Part $2${N}"; }
fail() { echo "${R}✘ ยังไม่ผ่าน: $*${N}" >&2; exit 1; }

usage() {
  cat <<'EOF'
ใช้: bash scripts/check.sh <day> <part>
  1 A  day1/terraform  versions.tf + providers.tf      (init -backend=false + validate)
  1 B  day1/terraform  main.tf + outputs.tf (flat)     (checks/partB)
  1 C  day1/terraform  validation + modules + moved    (checks/partC)
  2 A  day2/envs/dev   shop_env DNS + envs/dev         (checks/partA)
  2 B  day2/envs/prod  envs/prod                       (checks/partB)
  2 C  day2/argocd     helm_release ArgoCD             (checks/partC)
  3 A  day3/terraform  db + web VMs                    (checks/partA)
  3 B  day3/ansible    site.yml + role nginx           (syntax-check + ansible-lint)
EOF
}

# init แบบไม่แตะ remote state (-backend=false ใช้ backend เดิมถ้า setup.sh init ไว้แล้ว) + ติดตั้ง module ที่เพิ่งเพิ่ม
tf_ready() {
  local dir=$1
  terraform -chdir="$dir" init -backend=false -input=false >/dev/null || fail "terraform init ใน ${dir#"$REPO_ROOT"/} ไม่ผ่าน (ดู error ด้านบน)"
}

tf_check() { # <day> <part> <stack>
  local dir="$REPO_ROOT/$3" part="part$2"
  [[ -d "$dir/checks/$part" ]] || fail "ไม่พบ $3/checks/$part"
  terraform -chdir="$dir" fmt -check -recursive >/dev/null || fail "terraform fmt: รัน terraform -chdir=$3 fmt -recursive"
  tf_ready "$dir"
  echo "${B}▶ terraform -chdir=$3 test -test-directory=checks/$part${N}"
  terraform -chdir="$dir" test -test-directory="checks/$part" || fail "Day $1 Part $2: อ่าน error_message ด้านบนแล้วแก้ไฟล์ตาม TODO"
  pass "$1" "$2"
}

code() { grep -Ev '^[[:space:]]*#' "$1"; }   # ไม่นับบรรทัด comment (TODO)

day1_partA() {
  local dir="$REPO_ROOT/day1/terraform"
  grep -Eq 'required_version' <(code "$dir/versions.tf") || fail "versions.tf ยังไม่มี required_version"
  grep -Eq 'hashicorp/azurerm' <(code "$dir/versions.tf") || fail "versions.tf ยังไม่มี required_providers azurerm"
  grep -Eq 'backend[[:space:]]+"azurerm"' <(code "$dir/versions.tf") || fail "versions.tf ยังไม่มี backend \"azurerm\""
  grep -Eq 'use_azuread_auth[[:space:]]*=[[:space:]]*true' <(code "$dir/versions.tf") || fail "backend ต้องมี use_azuread_auth = true"
  grep -Eq 'provider[[:space:]]+"azurerm"' <(code "$dir/providers.tf") || fail "providers.tf ยังไม่มี provider \"azurerm\""
  grep -Eq 'resource_provider_registrations' <(code "$dir/providers.tf") || fail "provider ต้องมี resource_provider_registrations = \"none\""
  grep -Eq 'tags[[:space:]]*=' <(code "$dir/providers.tf") || fail "providers.tf ยังไม่มี locals { tags = ... }"
  terraform -chdir="$dir" fmt -check >/dev/null || fail "terraform fmt: รัน terraform -chdir=day1/terraform fmt"
  tf_ready "$dir"
  terraform -chdir="$dir" validate || fail "terraform validate ไม่ผ่าน"
  pass 1 A
  echo "ขั้นต่อไป: bash day1/setup.sh (init remote state จริง)"
}

day3_partB() {
  cd "$REPO_ROOT/day3/ansible"
  # syntax-check ไม่ถอดรหัส vault: ถ้ายังไม่ได้รัน day3/setup.sh ใช้ไฟล์ชั่วคราวแทน
  if [[ ! -f "$HOME/.shoplab-vault-pass" ]]; then
    ANSIBLE_VAULT_PASSWORD_FILE=$(mktemp); echo dummy >"$ANSIBLE_VAULT_PASSWORD_FILE"; export ANSIBLE_VAULT_PASSWORD_FILE
  fi
  for f in roles/nginx/tasks/main.yml roles/nginx/handlers/main.yml site.yml; do
    [[ -n "$(grep -Ev '^[[:space:]]*(#|$|\[\]|---)' "$f")" ]] || fail "$f ยังว่าง (ทำ TODO ในไฟล์)"
  done
  echo "${B}▶ ansible-playbook site.yml --syntax-check${N}"
  ansible-playbook -i localhost, site.yml --syntax-check || fail "syntax-check ไม่ผ่าน"
  if command -v ansible-lint >/dev/null; then
    echo "${B}▶ ansible-lint site.yml${N}"
    ansible-lint site.yml || fail "ansible-lint มีข้อผิดพลาด"
  else
    echo "(ข้าม ansible-lint: ยังไม่ได้ติดตั้ง)"
  fi
  pass 3 B
}

day=${1:-}; part=$(tr '[:lower:]' '[:upper:]' <<<"${2:-}")
case "$day$part" in
  1A) day1_partA ;;
  1B|1C) tf_check 1 "$part" day1/terraform ;;
  2A) tf_check 2 A day2/envs/dev ;;
  2B) tf_check 2 B day2/envs/prod ;;
  2C) tf_check 2 C day2/argocd ;;
  3A) tf_check 3 A day3/terraform ;;
  3B) day3_partB ;;
  *) usage; [[ "$day" == list ]] || exit 2 ;;
esac
