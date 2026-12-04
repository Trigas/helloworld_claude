#!/usr/bin/env bash
# Run the local hello-world server: nginx in front, the Python app behind it.
#
#   ./serve.sh start [auto|http|https]   start both (or reload nginx if running); default: auto
#   ./serve.sh stop | status | test
#   ./serve.sh reload                     reload the nginx config
#   ./serve.sh restart-app                restart the Python app (after changing its code)
#
# auto = HTTPS when a certificate exists (see ./cert.sh), otherwise HTTP only.
set -euo pipefail
source "$(dirname "$0")/scripts/common.sh"

mkdir -p "$ROOT/nginx/logs" "$ROOT/nginx/run"
chmod 700 "$ROOT/nginx/logs" "$ROOT/nginx/run"

API_SOCK="$ROOT/nginx/run/api.sock"
API_PID="$ROOT/nginx/run/api.pid"

# Build nginx/run/site.conf from the HTTP or HTTPS template.
render_site() {
  local mode="$1" template
  [[ "$ROOT" != *"|"* ]] || die "the project path must not contain '|'"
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
      -e "s|__ROOT__|$ROOT|g" \
      "$template" > "$ROOT/nginx/run/site.conf"
  MODE="$mode"
}

# --- The Python app (uv project in api/) ------------------------------------
app_running() { [[ -f "$API_PID" ]] && kill -0 "$(cat "$API_PID")" 2>/dev/null; }

start_app() {
  app_running && return 0
  # --reinstall-package: always install the current code (the version number
  # doesn't change between edits, so uv would otherwise keep the old copy).
  (cd "$ROOT/api" && uv sync --frozen --no-editable --reinstall-package hello-api --quiet) || die "uv sync failed"
  rm -f "$API_SOCK"
  # Started in a locked-down way:
  #  - umask 077: files it creates are private to you
  #  - ulimit -c 0: no core dumps (they could contain memory contents)
  #  - env -i: a minimal environment, so API keys or tokens in your shell
  #    are never visible to the app
  #  - uvicorn limits: max 20 simultaneous requests, short keep-alive,
  #    small connection backlog
  ( umask 077
    ulimit -c 0
    cd "$ROOT/api"
    nohup env -i HOME="$HOME" PATH="/usr/bin:/bin" LANG="en_US.UTF-8" PYTHONDONTWRITEBYTECODE=1 \
      .venv/bin/uvicorn hello_api.app:app --uds "$API_SOCK" \
      --no-server-header --no-date-header --log-level warning \
      --limit-concurrency 20 --backlog 64 --timeout-keep-alive 5 --timeout-graceful-shutdown 5 \
      >> "$ROOT/nginx/logs/api.log" 2>&1 &
    echo $! > "$API_PID" )
  for _ in $(seq 50); do
    # uvicorn makes the socket world-writable (0666); the run/ folder is already
    # private (700), and this tightens the socket itself too.
    [[ -S "$API_SOCK" ]] && chmod 600 "$API_SOCK" && return 0
    sleep 0.1
  done
  die "the Python app didn't start — see nginx/logs/api.log"
}

stop_app() {
  if app_running; then kill "$(cat "$API_PID")"; fi
  rm -f "$API_PID" "$API_SOCK"
}

show_urls() {
  local base
  if [[ "$MODE" == https ]]; then
    base="https://$DOMAIN:$HTTPS_PORT"
    echo "Serving $base  (http://…:$HTTP_PORT redirects there)"
  else
    base="http://hello.test:$HTTP_PORT"
    echo "Serving $base  (HTTP only — no certificate)"
  fi
  echo "Hidden page:  $base/twilight"
}

case "${1:-}" in
  start)
    render_site "${2:-auto}"
    nginx_cmd -t -q
    start_app
    if nginx_running; then nginx_cmd -s reload; else nginx_cmd; fi
    show_urls
    ;;
  reload)
    nginx_cmd -t -q && nginx_cmd -s reload && echo "reloaded"
    ;;
  restart-app)
    stop_app
    start_app
    echo "Python app restarted"
    ;;
  stop)
    # Signal the process directly: "nginx -s quit" would need a valid config.
    if nginx_running; then kill -QUIT "$(cat "$ROOT/nginx/run/nginx.pid")" && echo "nginx stopped"; else echo "nginx not running"; fi
    if app_running; then stop_app && echo "Python app stopped"; else stop_app; echo "Python app not running"; fi
    ;;
  status)
    if nginx_running; then
      echo "nginx:      running (pid $(cat "$ROOT/nginx/run/nginx.pid"))"
      grep -m1 -q 'ssl' "$ROOT/nginx/run/site.conf" && echo "mode:       https" || echo "mode:       http"
    else
      echo "nginx:      stopped"
    fi
    if app_running; then
      health="$(curl -s --max-time 2 --unix-socket "$API_SOCK" -H "Host: hello-api.internal" http://localhost/api/health || true)"
      echo "Python app: running (pid $(cat "$API_PID")) ${health:-no answer}"
    else
      echo "Python app: stopped"
    fi
    ;;
  test)
    render_site "${2:-auto}"
    nginx_cmd -t
    ;;
  *)
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
    ;;
esac
