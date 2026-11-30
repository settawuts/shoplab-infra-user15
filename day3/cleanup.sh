#!/usr/bin/env bash
# Day 3 cleanup (วันสุดท้าย): ลบเครื่อง Backoffice และตรวจว่าไม่มีอะไรค้าง
source "$(dirname "$0")/../scripts/lib.sh"
D="$(cd "$(dirname "$0")" && pwd)"
[[ "${1:-}" == "-y" ]] && ASSUME_YES=1
load_env
set_admin_cidr; ensure_ssh_key
tf_destroy "$D/terraform"
show_leftovers
log "ถ้ายังมี stack วันก่อนค้างอยู่ ให้รัน day1/cleanup.sh และ day2/cleanup.sh ด้วย"
