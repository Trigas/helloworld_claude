#!/usr/bin/env bash
# Probe the reverse proxy for common weaknesses. Run: ./scripts/check-proxy.sh
# The server must be running (./serve.sh start). Exits non-zero if any check fails.
set -uo pipefail
source "$(dirname "$0")/common.sh"

load_secrets || true
if grep -q 'ssl' "$ROOT/nginx/run/site.conf" 2>/dev/null; then
  BASE="https://$DOMAIN:$HTTPS_PORT"
  CURL=(curl -s --max-time 5)
else
  BASE="http://hello.test:$HTTP_PORT"
  CURL=(curl -s --max-time 5 --resolve "hello.test:$HTTP_PORT:127.0.0.1")
fi

pass=0; fail=0
check() {  # check "description" <command...>  (command succeeds = pass)
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "  ✅ $name"; pass=$((pass + 1))
  else echo "  ❌ $name"; fail=$((fail + 1)); fi
}
status()  { "${CURL[@]}" -o /dev/null -w '%{http_code}' "$@"; }
headers() { "${CURL[@]}" -o /dev/null -D - "$@" | tr -d '\r' | tr 'A-Z' 'a-z'; }
body()    { "${CURL[@]}" "$@"; }

echo "Checking $BASE"

echo "Routes"
check "/twilight answers 200"                       test "$(status "$BASE/twilight")" = 200
check "/api/health answers 200"                     test "$(status "$BASE/api/health")" = 200
check "unknown /api/other is stopped by nginx (404 page)" grep -q '404 — Not found' <(body "$BASE/api/other")
check "unknown /api/health/x is stopped by nginx (404 page)" grep -q '404 — Not found' <(body "$BASE/api/health/x")
check "path tricks are normalised (/api/../twilight)" grep -q 'twilight zone' <(body --path-as-is "$BASE/api/../twilight")
check "query strings are dropped (/twilight?x=1)"   test "$(status "$BASE/twilight?x=1")" = 200

echo "Methods and bodies"
check "POST is refused"                             test "$(status -X POST "$BASE/twilight")" = 403
check "DELETE is refused"                           test "$(status -X DELETE "$BASE/api/health")" = 403
check "large bodies are refused (413)"              test "$(status -X GET --data "$(head -c 4096 /dev/zero | tr '\0' a)" "$BASE/twilight")" = 413

echo "Response headers"
H="$(headers "$BASE/twilight")"
check "no 'server: uvicorn' (only 'server: nginx')" grep -qx 'server: nginx' <<<"$H"
check "no x-powered-by"                             bash -c '! grep -q "^x-powered-by" <<<"$1"' _ "$H"
check "no set-cookie"                               bash -c '! grep -q "^set-cookie" <<<"$1"' _ "$H"
check "content-security-policy present"             grep -q '^content-security-policy:' <<<"$H"
check "x-content-type-options: nosniff"             grep -q '^x-content-type-options: nosniff' <<<"$H"
check "dynamic page is not cached (no-store)"       grep -q '^cache-control: no-store' <<<"$H"
check "/api/health is not cached (no-store)"        grep -q '^cache-control: no-store' <<<"$(headers "$BASE/api/health")"

echo "Abuse"
codes="$(for _ in $(seq 40); do status "$BASE/twilight"; echo; done | sort | uniq -c)"
check "rapid requests to Python get rate-limited (429)" grep -q ' 429' <<<"$codes"

echo
echo "$pass passed, $fail failed"
[[ $fail -eq 0 ]]
