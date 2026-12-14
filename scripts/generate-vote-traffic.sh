#!/usr/bin/env bash

set -u

URL="${VOTE_URL:-http://127.0.0.1:36631/}"
INTERVAL_SECONDS="${VOTE_INTERVAL:-0.5}"
COOKIE_JAR="${VOTE_COOKIE_JAR:-/tmp/vote-canary-cookies.txt}"

usage() {
  cat <<EOF
Usage: $(basename "$0") [URL]

Generate continuous vote traffic.

Environment:
  VOTE_URL          Target URL (default: http://vote.localhost)
  VOTE_INTERVAL     Seconds between requests (default: 0.5)
  VOTE_COOKIE_JAR   Cookie file (default: /tmp/vote-canary-cookies.txt)

Example:
  $(basename "$0") http://localhost:8080
  VOTE_INTERVAL=0.2 ./scripts/generate-vote-traffic.sh
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

if [[ $# -gt 1 ]]; then
  usage
  exit 2
fi

if [[ $# -eq 1 ]]; then
  URL="$1"
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "curl is required" >&2
  exit 1
fi

total=0
success=0
failed=0
choice=a

trap 'echo; echo "Requests: $total, Success: $success, HTTP errors: $failed"; exit 0' INT TERM

echo "Sending continuous vote traffic to $URL"
echo "Interval: ${INTERVAL_SECONDS}s"
echo "Press Ctrl+C to stop"

while true; do
  total=$((total + 1))

  status=$(curl -sS \
    --connect-timeout 2 \
    --max-time 5 \
    --cookie "$COOKIE_JAR" \
    --cookie-jar "$COOKIE_JAR" \
    --data "vote=$choice" \
    --output /dev/null \
    --write-out "%{http_code}" \
    "$URL/" 2>/dev/null || true)

  if [[ "$status" =~ ^2[0-9][0-9]$ || "$status" =~ ^3[0-9][0-9]$ ]]; then
    success=$((success + 1))
  else
    failed=$((failed + 1))
  fi

  if [[ "$choice" == "a" ]]; then
    choice=b
  else
    choice=a
  fi

  printf "\rRequests: %d | Success: %d | Errors: %d | Last HTTP: %s" \
    "$total" "$success" "$failed" "${status:-none}"

  sleep "$INTERVAL_SECONDS"
done
