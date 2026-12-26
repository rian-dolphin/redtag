#!/usr/bin/env bash
# Crashes a real app in different ways and checks that it keeps serving.
# Usage: check.sh PROGRAM (built from restarts.main)
set -euo pipefail
export BLOOD_BACKTRACE=0
url=http://127.0.0.1:8098
log=$(mktemp)
fail() { echo "FAILED: $1"; cat "$log"; exit 1; }
get() { curl -s -m 5 "$url$1" || true; }
serving() { for _ in $(seq 100); do [ "$(get /)" = ok ] && return; sleep 0.05; done; fail "$1"; }
gone() { for _ in $(seq 100); do kill -0 "$1" 2>/dev/null || return 0; sleep 0.05; done; fail "$2"; }

"$1" 2>"$log" & parent=$!
trap 'kill -9 $parent 2>/dev/null || true' EXIT
serving "it never started"
[ "$(get /item/1)" = 2 ] || fail "a good page"

for i in $(seq 20); do get /item/9 >/dev/null; serving "not back after crash $i"; done
# The job may crash the app before this request is answered.
curl -s -m 5 -X POST "$url/job" >/dev/null || true
sleep 0.5
serving "not back after a job crashed"
kill -9 "$(pgrep -P $parent)"
sleep 0.2
serving "not back after the system killed the app"
[ "$(grep -c 'the app crashed' "$log")" = 22 ] || fail "expected 22 restarts in the log"
grep -q 'index 9 out of bounds' "$log" || fail "the log should say what crashed"

second=$(mktemp)
if "$1" 2>"$second"; then fail "a second copy should fail on the taken port"; fi
grep -q 'port 8098 is already in use' "$second" || fail "it should say that the port is taken"

kill -TERM $parent
wait $parent || fail "SIGTERM should end it cleanly"

"$1" 2>"$log" & parent=$!
serving "it didn't start a second time"
child=$(pgrep -P $parent)
kill -9 $parent
gone "$child" "the app outlived its parent"
echo "restarts: all good"
