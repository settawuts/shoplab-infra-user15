#!/usr/bin/env bash
# Day 2 setup: ตรวจ Cloudflare token / ค่า lab.env, SSH key, init state ทั้ง 3 stack
source "$(dirname "$0")/../scripts/lib.sh"
D="$(cd "$(dirname "$0")" && pwd)"
load_env
require_cmd terraform kubectl helm jq curl
check_az
[[ -n "${CLOUDFLARE_API_TOKEN:-}" ]] || die "ไม่พบ CLOUDFLARE_API_TOKEN: เพิ่มเป็น Codespaces secret แล้ว Rebuild/Restart Codespace"
for v in LAB_DOMAIN CLOUDFLARE_ZONE_ID GITOPS_REPO_URL; do
  [[ -n "${!v:-}" && "${!v}" != *CHANGE-ME* ]] || die "ตั้งค่า $v ใน lab.env"
done
curl -fsS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  "https://api.cloudflare.com/client/v4/zones/$CLOUDFLARE_ZONE_ID" | jq -e '.success' >/dev/null \
  && ok "Cloudflare token อ่าน zone $LAB_DOMAIN ได้" || die "Cloudflare token ใช้กับ zone นี้ไม่ได้"
ensure_ssh_key

# ผูก GitHub Actions (OIDC) ของ repo เรา (GitHub ส่วนตัวได้) กับ Managed Identity id-shoplab-ci-$STUDENT_ID
REPO="${GITHUB_REPOSITORY:-$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)}"
if [[ -n "$REPO" ]]; then
  fic=(-g "$RESOURCE_GROUP" --identity-name "id-shoplab-ci-$STUDENT_ID" -n github-pr
       --issuer https://token.actions.githubusercontent.com --audiences api://AzureADTokenExchange
       --subject "repo:$REPO:pull_request" -o none)
  az identity federated-credential create "${fic[@]}" 2>/dev/null || az identity federated-credential update "${fic[@]}"
  ok "GitHub Actions ของ $REPO ใช้ OIDC เข้า id-shoplab-ci-$STUDENT_ID ได้ (plan บน PR)"
else
  warn "หา repo GitHub ไม่เจอ: รันใน Codespace ของ repo shoplab-infra-$STUDENT_ID หรือ gh auth login ก่อน"
fi
tf_init "$D/envs/dev"  day2-dev
tf_init "$D/envs/prod" day2-prod
tf_init "$D/argocd"    day2-argocd
cat <<MSG

ตั้งค่า GitHub Actions (CI plan บน PR) ใน repo shoplab-infra ของคุณ:
  # Codespace token มีสิทธิ์แค่ repo นี้ ตั้ง variable/secret และ push ไป fork shoplab-gitops ไม่ได้ → login gh ด้วยบัญชีของคุณก่อน
  unset GITHUB_TOKEN; gh auth login -h github.com -w -s repo,workflow; gh auth setup-git
  gh variable set STUDENT_ID         --body "$STUDENT_ID"
  gh variable set STUDENT_NUM        --body "$STUDENT_NUM"
  gh variable set LAB_DOMAIN         --body "$LAB_DOMAIN"
  gh variable set CLOUDFLARE_ZONE_ID --body "$CLOUDFLARE_ZONE_ID"
  gh variable set AZURE_TENANT_ID       --body "$ARM_TENANT_ID"
  gh variable set AZURE_SUBSCRIPTION_ID --body "$AZ_SUBSCRIPTION_ID"
  gh variable set AZURE_CLIENT_ID       --body "\$(az identity show -g $RESOURCE_GROUP -n id-shoplab-ci-$STUDENT_ID --query clientId -o tsv)"
  gh variable set TFSTATE_RG            --body "$TFSTATE_RG"
  gh variable set TFSTATE_ACCOUNT       --body "$TFSTATE_ACCOUNT"
  gh variable set SSH_PUBLIC_KEY        --body "\$(cat $SSH_KEY.pub)"
  gh secret   set CLOUDFLARE_API_TOKEN

ต่อไป: bash day2/run.sh web
MSG
