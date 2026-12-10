#!/usr/bin/env bash
# Sekali jalan di server (Ubuntu + PostgreSQL host + nginx), idempoten:
#   bash setup-server.sh
# Membuat database & role, .env berisi rahasia acak, unit systemd, dan situs
# nginx. Password akun awal disimpan di ~/sissi-billing-service/initial-credentials.txt
# (hanya bisa dibaca pemilik) — tidak pernah dicetak ke layar.
set -euo pipefail
APP_DIR=/home/ubuntu/sissi-billing-service
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$APP_DIR"
cd /tmp

rand() { openssl rand -hex "$1"; }

if [ ! -f "$APP_DIR/.env" ]; then
  DB_PASS=$(rand 24)
  OWNER_PASS=$(rand 6)
  KASIR_PASS=$(rand 6)
  sudo -u postgres psql -v ON_ERROR_STOP=1 -q <<SQL
DO \$\$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sissi_billing') THEN
    CREATE ROLE sissi_billing LOGIN PASSWORD '${DB_PASS}';
  ELSE
    ALTER ROLE sissi_billing WITH LOGIN PASSWORD '${DB_PASS}';
  END IF;
END \$\$;
SQL
  if ! sudo -u postgres psql -tAc "SELECT 1 FROM pg_database WHERE datname='sissi_billing'" | grep -q 1; then
    sudo -u postgres createdb -O sissi_billing sissi_billing
  fi
  umask 077
  cat > "$APP_DIR/.env" <<ENV
GIN_MODE=release
PORT=8095
SERVER_BIND_ADDR=127.0.0.1
TRUSTED_PROXIES=127.0.0.1
DISABLE_DISCOVERY=true
APP_TIMEZONE=Asia/Jakarta
WEB_DIR=${APP_DIR}/web

DB_HOST=127.0.0.1
DB_PORT=5432
DB_NAME=sissi_billing
DB_USER=sissi_billing
DB_PASS=${DB_PASS}
DB_TIMEZONE=Asia/Jakarta
DB_MAX_CONNS=10

JWT_SECRET=$(rand 32)
SEED_OWNER_PASSWORD=${OWNER_PASS}
SEED_KASIR_PASSWORD=${KASIR_PASS}
ENV
  cat > "$APP_DIR/initial-credentials.txt" <<CRED
Sissi Billing — akun awal (ganti setelah login pertama)
Pemilik : admin / ${OWNER_PASS}
Kasir   : kasir / ${KASIR_PASS}
CRED
  chmod 600 "$APP_DIR/.env" "$APP_DIR/initial-credentials.txt"
  echo "✓ Database & .env dibuat"
else
  echo "• .env sudah ada — dilewati"
fi
# Server lama (sebelum kasir web): tambahkan WEB_DIR tanpa menyentuh rahasia.
if ! grep -q '^WEB_DIR=' "$APP_DIR/.env"; then
  echo "WEB_DIR=${APP_DIR}/web" >> "$APP_DIR/.env"
  echo "✓ WEB_DIR ditambahkan ke .env"
fi

sudo cp "$HERE/sissi-billing.service" /etc/systemd/system/sissi-billing.service
# Backup harian database (lihat sissi-billing-backup).
sudo install -m 0755 "$HERE/sissi-billing-backup" /usr/local/sbin/sissi-billing-backup
sudo cp "$HERE/sissi-billing-backup.service" "$HERE/sissi-billing-backup.timer" /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable sissi-billing.service >/dev/null
sudo systemctl enable --now sissi-billing-backup.timer >/dev/null
# Folder unduhan publik (APK TV) yang disajikan nginx di /download/.
sudo install -d -o ubuntu -g www-data -m 0755 /var/www/sissi-billing/download

if [ ! -e /etc/nginx/sites-enabled/sissi-billing ]; then
  sudo cp "$HERE/nginx-billing.conf" /etc/nginx/sites-available/sissi-billing
  sudo ln -s /etc/nginx/sites-available/sissi-billing /etc/nginx/sites-enabled/sissi-billing
  sudo nginx -t
  sudo systemctl reload nginx
  echo "✓ Situs nginx apibilling.sissi.id dipasang (HTTP). Jalankan certbot setelah DNS siap."
else
  echo "• Situs nginx sudah ada — dilewati"
fi
