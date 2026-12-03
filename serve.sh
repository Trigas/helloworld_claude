#!/usr/bin/env bash
# Run the local hello-world nginx server.
#
#   ./serve.sh start [auto|http|https]   start (or reload if running); default: auto
#   ./serve.sh stop | reload | status | test
#
# auto = HTTPS when a certificate exists (see ./cert.sh), otherwise HTTP only.
set -euo pipefail
source "$(dirname "$0")/scripts/common.sh"

mkdir -p "$ROOT/nginx/logs" "$ROOT/nginx/run"
chmod 700 "$ROOT/nginx/logs" "$ROOT/nginx/run"

# Build nginx/run/site.conf from the HTTP or HTTPS template.
render_site() {
  local mode="$1" template
  load_secrets || true
  if [[ "$mode" == auto ]]; then
    cert_exists && mode=https || mode=http
  fi
  if [[ "$mode" == https ]]; then
    cert_exists || die "no certificate yet — run ./cert.sh issue first"
    template="$ROOT/nginx/templates/https.conf.template"
  else
    template="$ROOT/nginx/templates/http.conf.template"
  fi
  # Values were validated in load_secrets, so they are safe to put in the config.
  sed -e "s|__DOMAIN__|$DOMAIN|g" \
      -e "s|__HTTP_PORT__|$HTTP_PORT|g" \
      -e "s|__HTTPS_PORT__|$HTTPS_PORT|g" \
      -e "s|__CERT_DIR__|$CERT_DIR|g" \
      "$template" > "$ROOT/nginx/run/site.conf"
  MODE="$mode"
}

show_urls() {
  if [[ "$MODE" == https ]]; then
    echo "Serving https://$DOMAIN:$HTTPS_PORT  (http://…:$HTTP_PORT redirects there)"
  else
    echo "Serving http://hello.test:$HTTP_PORT  (HTTP only — no certificate)"
  fi
}

case "${1:-}" in
  start)
    render_site "${2:-auto}"
    nginx_cmd -t -q
    if nginx_running; then nginx_cmd -s reload; else nginx_cmd; fi
    show_urls
    ;;
  reload)
    nginx_cmd -t -q && nginx_cmd -s reload && echo "reloaded"
    ;;
  stop)
    # Signal the process directly: "nginx -s quit" would need a valid config.
    if nginx_running; then kill -QUIT "$(cat "$ROOT/nginx/run/nginx.pid")" && echo "stopped"; else echo "not running"; fi
    ;;
  status)
    if nginx_running; then
      echo "running (pid $(cat "$ROOT/nginx/run/nginx.pid"))"
      grep -m1 -q 'ssl' "$ROOT/nginx/run/site.conf" && echo "mode: https" || echo "mode: http"
    else
      echo "stopped"
    fi
    ;;
  test)
    render_site "${2:-auto}"
    nginx_cmd -t
    ;;
  *)
    sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
    ;;
esac
