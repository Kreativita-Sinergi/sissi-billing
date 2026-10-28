#!/usr/bin/env bash
# Build & kirim versi terbaru ke server, lalu restart layanan.
#   ./deploy/linux/deploy.sh                 # default ubuntu@129.226.155.180
#   SERVER=user@host ./deploy/linux/deploy.sh
set -euo pipefail
SERVER="${SERVER:-ubuntu@129.226.155.180}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

go test ./... >/dev/null
VERSION=$(git rev-parse --short HEAD 2>/dev/null || echo dev)
GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags="-s -w -X main.AppVersion=1.0.0+$VERSION" -o bin/sissi-billing-linux .

scp -q deploy/linux/* "$SERVER:/tmp/"
ssh "$SERVER" 'mkdir -p ~/sissi-billing-service/deploy && cp /tmp/sissi-billing.service /tmp/nginx-billing.conf /tmp/setup-server.sh ~/sissi-billing-service/deploy/ && bash ~/sissi-billing-service/deploy/setup-server.sh'
scp -q bin/sissi-billing-linux "$SERVER:/home/ubuntu/sissi-billing-service/sissi-billing.new"
ssh "$SERVER" 'set -e; cd ~/sissi-billing-service
  [ -f sissi-billing ] && cp sissi-billing sissi-billing.prev
  mv sissi-billing.new sissi-billing && chmod +x sissi-billing
  sudo systemctl restart sissi-billing
  for i in $(seq 1 20); do curl -fs http://127.0.0.1:8095/health >/dev/null && break; sleep 1; done
  curl -fs http://127.0.0.1:8095/health && echo
  echo "$(date -u +%FT%TZ) '"$VERSION"'" >> deploy-history.log'
echo "✓ Terpasang versi $VERSION di $SERVER"
