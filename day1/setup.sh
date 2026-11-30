#!/usr/bin/env bash
# Day 1 setup: ตรวจเครื่องมือ, Azure login + RG ของตัวเอง, init remote state
source "$(dirname "$0")/../scripts/lib.sh"
DIR="$(cd "$(dirname "$0")" && pwd)/terraform"

load_env
bash "$REPO_ROOT/scripts/check-tools.sh" || die "เครื่องมือไม่ครบ: bash scripts/install-tools.sh"
check_az
ensure_ssh_key
tf_init "$DIR" day1-foundation
ok "Day 1 พร้อม: bash day1/run.sh"
