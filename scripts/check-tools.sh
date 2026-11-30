#!/usr/bin/env bash
# ตรวจว่าเครื่องมือครบ และแสดงเวอร์ชัน
export PATH="$HOME/.local/bin:$PATH"
fail=0
check() {
  local name=$1; shift
  if command -v "$name" >/dev/null; then printf '  \033[32m✔\033[0m %-16s %s\n' "$name" "$("$@" 2>&1 | head -1)"
  else printf '  \033[31m✘\033[0m %-16s ไม่พบ\n' "$name"; fail=1; fi
}
echo "ShopLab tool check"
check terraform terraform version
check tflint tflint --version
check az az version --query "\"azure-cli\"" -o tsv
check kubectl kubectl version --client
check helm helm version --short
check argocd argocd version --client --short
check ansible ansible --version
check ansible-lint ansible-lint --version
check gh gh --version
check jq jq --version
exit $fail
