# Shared settings for serve.sh and cert.sh — sourced, not run.
# shellcheck shell=bash

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NGINX="${NGINX:-/opt/homebrew/opt/nginx/bin/nginx}"
HTTP_PORT="${HTTP_PORT:-8080}"
HTTPS_PORT="${HTTPS_PORT:-8443}"

# Everything secret or machine-specific lives OUTSIDE the repo.
STATE_DIR="${HELLO_STATE_DIR:-$HOME/.config/helloworld_claude}"
SECRETS_FILE="$STATE_DIR/duckdns.env"
CERT_DIR="$STATE_DIR/letsencrypt"

# Pinned versions: only upgrade on purpose (supply-chain safety).
CERTBOT_PKG="certbot==5.10.0"
DUCKDNS_PLUGIN_PKG="certbot-dns-duckdns==1.10.0"

die() { echo "error: $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] && die "don't run this as root; nothing here needs it"

# Load DUCKDNS_SUBDOMAIN and DUCKDNS_TOKEN from the secrets file.
# The file is parsed, never "source"d, so it can't run code.
DOMAIN=""
DUCKDNS_SUBDOMAIN=""
DUCKDNS_TOKEN=""
load_secrets() {
  [[ -f "$SECRETS_FILE" ]] || return 1
  local perms
  perms="$(stat -f '%Lp' "$SECRETS_FILE")"
  [[ "$perms" == 600 ]] || die "$SECRETS_FILE must be private: chmod 600 \"$SECRETS_FILE\""
  local key value
  while IFS='=' read -r key value; do
    value="${value%$'\r'}"
    case "$key" in
      DUCKDNS_SUBDOMAIN) [[ "$value" =~ ^[a-z0-9-]{1,63}$ ]] && DUCKDNS_SUBDOMAIN="$value" ;;
      DUCKDNS_TOKEN)     [[ "$value" =~ ^[0-9a-fA-F-]{36}$ ]] && DUCKDNS_TOKEN="$value" ;;
    esac
  done < "$SECRETS_FILE"
  [[ -n "$DUCKDNS_SUBDOMAIN" && -n "$DUCKDNS_TOKEN" ]] || return 1
  DOMAIN="$DUCKDNS_SUBDOMAIN.duckdns.org"
}

cert_exists() {
  [[ -n "$DOMAIN" && -f "$CERT_DIR/live/$DOMAIN/fullchain.pem" && -f "$CERT_DIR/live/$DOMAIN/privkey.pem" ]]
}

nginx_cmd() { "$NGINX" -p "$ROOT/" -c nginx/nginx.conf "$@"; }

nginx_running() {
  local pidfile="$ROOT/nginx/run/nginx.pid"
  [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null
}
