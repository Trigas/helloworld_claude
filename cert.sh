#!/usr/bin/env bash
# Get and renew a free, publicly trusted Let's Encrypt certificate for a
# DuckDNS subdomain, proving ownership through DNS (no open ports needed).
#
#   ./cert.sh setup            create the private settings file (once)
#   ./cert.sh dns              point the DuckDNS name at 127.0.0.1
#   ./cert.sh issue [--test]   get the certificate (--test: Let's Encrypt staging)
#   ./cert.sh renew            renew if it expires within 30 days, then reload nginx
#   ./cert.sh status           show the certificate's name and expiry date
set -euo pipefail
source "$(dirname "$0")/scripts/common.sh"
umask 077   # everything this script creates is private to you

need_secrets() {
  load_secrets || die "fill in $SECRETS_FILE first (run ./cert.sh setup)"
}

# certbot runs through uv, pinned, with all its files under $STATE_DIR.
certbot() {
  DUCKDNS_TOKEN="$DUCKDNS_TOKEN" uvx --from "$CERTBOT_PKG" --with "$DUCKDNS_PLUGIN_PKG" certbot \
    --config-dir "$CERT_DIR" --work-dir "$STATE_DIR/work" --logs-dir "$STATE_DIR/logs" "$@"
}

# Call the DuckDNS API. The token goes through stdin, not the command line,
# so it never shows up in `ps` or shell history.
duckdns_update() {
  curl -sS --fail --max-time 20 --config - <<EOF
url = "https://www.duckdns.org/update?domains=$DUCKDNS_SUBDOMAIN&token=$DUCKDNS_TOKEN&$1&verbose=true"
EOF
}

case "${1:-}" in
  setup)
    mkdir -p "$STATE_DIR"
    chmod 700 "$STATE_DIR"
    if [[ ! -f "$SECRETS_FILE" ]]; then
      printf 'DUCKDNS_SUBDOMAIN=\nDUCKDNS_TOKEN=\n' > "$SECRETS_FILE"
      chmod 600 "$SECRETS_FILE"
    fi
    echo "Now edit $SECRETS_FILE:"
    echo "  DUCKDNS_SUBDOMAIN = your name without .duckdns.org (e.g. trigas-hello)"
    echo "  DUCKDNS_TOKEN     = the token shown at the top of https://www.duckdns.org"
    ;;
  dns)
    need_secrets
    # 127.0.0.1 = "this machine", so no /etc/hosts edit is needed.
    duckdns_update "ip=127.0.0.1" | head -2 | paste -sd' ' -
    ;;
  issue)
    need_secrets
    server=()
    if [[ "${2:-}" == "--test" ]]; then
      server=(--test-cert)
    elif cert_exists && openssl x509 -in "$CERT_DIR/live/$DOMAIN/fullchain.pem" -noout -issuer | grep -qi staging; then
      # A leftover test certificate would block the real one: remove it first.
      echo "Removing the test certificate before requesting the real one…"
      certbot delete --non-interactive --cert-name "$DOMAIN"
    fi
    certbot certonly ${server[@]+"${server[@]}"} \
      --non-interactive --agree-tos --register-unsafely-without-email \
      --authenticator dns-duckdns \
      --dns-duckdns-token-env DUCKDNS_TOKEN \
      --dns-duckdns-propagation-seconds 60 \
      --key-type ecdsa --elliptic-curve secp256r1 \
      --cert-name "$DOMAIN" -d "$DOMAIN"
    echo "Done. Start or switch the server with: ./serve.sh start"
    ;;
  renew)
    need_secrets
    certbot renew --non-interactive
    if nginx_running; then nginx_cmd -s reload && echo "nginx reloaded"; fi
    ;;
  status)
    need_secrets
    cert_exists || die "no certificate for $DOMAIN yet (./cert.sh issue)"
    openssl x509 -in "$CERT_DIR/live/$DOMAIN/fullchain.pem" -noout -subject -issuer -enddate
    ;;
  *)
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
    ;;
esac
