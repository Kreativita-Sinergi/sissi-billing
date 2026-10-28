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

# Kasir web (repo sissi-billing-web di sebelah repo ini) ikut dibangun dan
# disajikan server Go dari WEB_DIR.
WEB_SRC="${WEB_SRC:-$ROOT/../sissi-billing-web}"
if [ -f "$WEB_SRC/package.json" ]; then
  (cd "$WEB_SRC" && npm ci --no-audit --no-fund --silent && npm run build --silent >/dev/null)
  # Tanpa atribut macOS (xattr) yang membuat tar di server berisik.
  COPYFILE_DISABLE=1 tar --no-xattrs -C "$WEB_SRC/dist" -czf bin/web.tgz .
else
  echo "• $WEB_SRC tidak ada — kasir web tidak ikut dikirim"
fi

scp -q deploy/linux/* "$SERVER:/tmp/"
ssh "$SERVER" 'mkdir -p ~/sissi-billing-service/deploy && cp /tmp/sissi-billing.service /tmp/nginx-billing.conf /tmp/setup-server.sh /tmp/sissi-billing-backup /tmp/sissi-billing-backup.service /tmp/sissi-billing-backup.timer ~/sissi-billing-service/deploy/ && bash ~/sissi-billing-service/deploy/setup-server.sh'
scp -q bin/sissi-billing-linux "$SERVER:/home/ubuntu/sissi-billing-service/sissi-billing.new"
if [ -f bin/web.tgz ]; then
  scp -q bin/web.tgz "$SERVER:/tmp/sissi-billing-web.tgz"
  # Tukar folder sekaligus supaya tidak ada saat berkas web setengah tersalin.
  ssh "$SERVER" 'set -e; cd ~/sissi-billing-service
    rm -rf web.new && mkdir web.new && tar -xzf /tmp/sissi-billing-web.tgz -C web.new && rm /tmp/sissi-billing-web.tgz
    rm -rf web.prev; [ -d web ] && mv web web.prev; mv web.new web'
fi
ssh "$SERVER" 'set -e; cd ~/sissi-billing-service
  [ -f sissi-billing ] && cp sissi-billing sissi-billing.prev
  mv sissi-billing.new sissi-billing && chmod +x sissi-billing
  sudo systemctl restart sissi-billing
  for i in $(seq 1 20); do curl -fs http://127.0.0.1:8095/health >/dev/null && break; sleep 1; done
  curl -fs http://127.0.0.1:8095/health && echo
  echo "$(date -u +%FT%TZ) '"$VERSION"'" >> deploy-history.log'
echo "✓ Terpasang versi $VERSION di $SERVER"
