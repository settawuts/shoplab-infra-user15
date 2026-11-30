#!/usr/bin/env bash
# Day 1 run: fmt/validate → plan → apply → ทดสอบหน้าเว็บ
# ใช้: bash day1/run.sh [plan|apply|test]   (ค่าเริ่มต้น apply)
source "$(dirname "$0")/../scripts/lib.sh"
DIR="$(cd "$(dirname "$0")" && pwd)/terraform"
load_env
ensure_ssh_key

case "${1:-apply}" in
  plan)
    tf_quality "$DIR"
    terraform -chdir="$DIR" plan -input=false ;;
  apply)
    tf_quality "$DIR"
    tf_apply "$DIR"
    "$0" test ;;
  test)
    for url in $(terraform -chdir="$DIR" output -json web_urls | jq -r '.[]'); do
      wait_http "$url" "ShopLab · $STUDENT_ID" 30 || true
    done
    terraform -chdir="$DIR" plan -input=false -detailed-exitcode >/dev/null \
      && ok "Checkpoint: terraform plan → No changes" || warn "plan ยังมีการเปลี่ยนแปลง" ;;
  *) die "usage: $0 [plan|apply|test]" ;;
esac
