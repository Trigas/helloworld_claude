#!/usr/bin/env bash
# Manage the local hello-world nginx server.
# Usage: ./serve.sh start|stop|reload|status
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
NGINX=/opt/homebrew/opt/nginx/bin/nginx
CONF=nginx/nginx.conf
mkdir -p "$ROOT/nginx/logs" "$ROOT/nginx/run"

case "${1:-}" in
  start)  "$NGINX" -p "$ROOT/" -c "$CONF" && echo "Serving http://hello.test:8080" ;;
  stop)   "$NGINX" -p "$ROOT/" -c "$CONF" -s stop ;;
  reload) "$NGINX" -p "$ROOT/" -c "$CONF" -s reload ;;
  status) [[ -f "$ROOT/nginx/run/nginx.pid" ]] && kill -0 "$(cat "$ROOT/nginx/run/nginx.pid")" 2>/dev/null \
            && echo "running (pid $(cat "$ROOT/nginx/run/nginx.pid"))" || echo "stopped" ;;
  *)      echo "Usage: $0 start|stop|reload|status"; exit 1 ;;
esac
