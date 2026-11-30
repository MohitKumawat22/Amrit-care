#!/usr/bin/env bash
# One-time setup for a fresh Ubuntu 24.04 EC2 / Lightsail instance.
# Usage (on the server):
#   curl -fsSL https://raw.githubusercontent.com/MohitKumawat22/amrit-care/main/deploy/setup-server.sh -o setup-server.sh
#   bash setup-server.sh
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/MohitKumawat22/amrit-care.git}"
APP_DIR="${APP_DIR:-$HOME/amrit-care}"

echo "==> Adding 2 GB swap (the Next.js build needs more than 1 GB RAM)"
if ! sudo swapon --show | grep -q '/swapfile'; then
  sudo fallocate -l 2G /swapfile
  sudo chmod 600 /swapfile
  sudo mkswap /swapfile
  sudo swapon /swapfile
  echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab >/dev/null
fi

echo "==> Installing Docker, Compose and git"
sudo apt-get update -y
sudo apt-get install -y docker.io docker-compose-v2 docker-buildx git
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"

echo "==> Getting the code"
if [ ! -d "$APP_DIR/.git" ]; then
  git clone "$REPO_URL" "$APP_DIR"
fi
cd "$APP_DIR"
chmod +x deploy/*.sh

if [ ! -f .env ]; then
  cp deploy/production.env.example .env
  chmod 600 .env
fi

cat <<EOF

Setup done.
Next:
  1. Log out and back in (so your user can run docker without sudo)
  2. cd $APP_DIR && nano .env      # paste the production values
  3. ./deploy/update.sh            # build and start
EOF
