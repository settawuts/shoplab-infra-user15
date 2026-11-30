#!/usr/bin/env bash
# Day 1 cleanup: ต้องรันก่อนกลับทุกครั้ง (ใช้ -y เพื่อไม่ถาม)
source "$(dirname "$0")/../scripts/lib.sh"
DIR="$(cd "$(dirname "$0")" && pwd)/terraform"
[[ "${1:-}" == "-y" ]] && ASSUME_YES=1
load_env
ensure_ssh_key
tf_destroy "$DIR"
show_leftovers
