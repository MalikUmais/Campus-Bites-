#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../server"
export FIREBASE_PROJECT_ID=demo-campus-bites
export FIREBASE_AUTH_EMULATOR_HOST="${FIREBASE_AUTH_EMULATOR_HOST:-127.0.0.1:9099}"
export FIRESTORE_EMULATOR_HOST="${FIRESTORE_EMULATOR_HOST:-127.0.0.1:8081}"
export PORT=8080
export TEST_API_BASE_URL=http://127.0.0.1:8080
dart run bin/server.dart &
api_pid=$!
trap 'kill "$api_pid" 2>/dev/null || true' EXIT
for attempt in {1..30}; do
  if curl --fail --silent "$TEST_API_BASE_URL/healthz" > /dev/null; then
    dart test --reporter expanded
    exit
  fi
  sleep 1
done
echo "The Dart API did not start in time." >&2
exit 1
