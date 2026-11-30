#!/usr/bin/env bash
# ติดตั้งเครื่องมือของคอร์ส (Codespace รันให้อัตโนมัติตอนสร้าง, รันซ้ำได้)
# terraform, az, kubectl, helm, gh มาจาก devcontainer features
set -euo pipefail

ANSIBLE_VERSION="${ANSIBLE_VERSION:-10.7.0}"   # community package = ansible-core 2.17 + collections
ARGOCD_VERSION="${ARGOCD_VERSION:-v2.13.3}"

OS="$(uname -s)"
case "$(uname -m)" in
  x86_64) ARCH=amd64 ;;
  aarch64|arm64) ARCH=arm64 ;;
  *) echo "unsupported architecture: $(uname -m)"; exit 1 ;;
esac

export PATH="$HOME/.local/bin:$PATH"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

case "$OS" in
  Darwin)
    if ! command -v brew >/dev/null; then
      echo "Homebrew is required. Install it from https://brew.sh/"
      exit 1
    fi

    brew install pipx jq unzip curl git gettext libpq

    # libpq (psql) and gettext (envsubst) may not be linked into the default PATH.
    export PATH="$(brew --prefix libpq)/bin:$(brew --prefix gettext)/bin:$PATH"
    ;;
  Linux)
    SUDO=""
    [[ $EUID -ne 0 ]] && SUDO=sudo

    $SUDO apt-get update -qq
    $SUDO apt-get install -y -qq pipx jq unzip curl git openssh-client postgresql-client gettext-base >/dev/null
    ;;
  *)
    echo "unsupported operating system: $OS"
    exit 1
    ;;
esac

if ! command -v ansible >/dev/null; then
  pipx install --include-deps "ansible==${ANSIBLE_VERSION}"
fi

command -v ansible-lint >/dev/null || pipx install ansible-lint

ansible-galaxy collection install -r "$ROOT/day3/ansible/requirements.yml" >/dev/null

# Python SDK ที่ azure.azcollection (dynamic inventory) ต้องใช้ ติดตั้งใน venv ของ ansible
AZREQ=$(find "$HOME/.ansible/collections" "$HOME/.local/share/pipx/venvs/ansible" \
  -path '*azure/azcollection/requirements.txt' 2>/dev/null | head -1)
[[ -n "$AZREQ" ]] && pipx runpip ansible install -q -r "$AZREQ"

if ! command -v argocd >/dev/null; then
  case "$OS" in
    Darwin) ARGOCD_OS=darwin ;;
    Linux)  ARGOCD_OS=linux ;;
  esac

  mkdir -p "$HOME/.local/bin"
  curl -fsSL \
    -o "$HOME/.local/bin/argocd" \
    "https://github.com/argoproj/argo-cd/releases/download/${ARGOCD_VERSION}/argocd-${ARGOCD_OS}-${ARCH}"
  chmod 0755 "$HOME/.local/bin/argocd"
fi

[[ -f "$ROOT/lab.env" ]] || cp "$ROOT/lab.env.example" "$ROOT/lab.env"
bash "$ROOT/scripts/check-tools.sh" || true