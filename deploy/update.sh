#!/usr/bin/env bash
# Pull the latest code, rebuild and restart. Run on the server from anywhere.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo "Missing .env — run: cp deploy/production.env.example .env  and fill it in." >&2
  exit 1
fi

git pull --ff-only
docker compose build
docker compose up -d --remove-orphans
docker image prune -f >/dev/null
docker compose ps
