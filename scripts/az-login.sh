#!/usr/bin/env bash
# Login Azure ด้วย device code (ใช้ใน Codespace ได้) แล้วเลือก Lab subscription
source "$(dirname "$0")/lib.sh"
LOGIN_ONLY=1 load_env
az login --tenant "$AZ_TENANT_ID" --use-device-code --output none
az account set --subscription "$AZ_SUBSCRIPTION_ID"
load_env
check_az
ok "STUDENT_ID = $STUDENT_ID"
