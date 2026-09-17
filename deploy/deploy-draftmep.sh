#!/usr/bin/env bash
# Deploy draftmep.web.id ke VPS — aman, tidak ganggu site lain / Harmes
# Cara pakai (di VPS, sebagai root/sudo):
#   1. Upload folder project ke /tmp/draftmep (scp/rsync/git)
#   2. chmod +x /tmp/draftmep/deploy/deploy-draftmep.sh
#   3. sudo /tmp/draftmep/deploy/deploy-draftmep.sh
set -euo pipefail

SRC_DIR="/tmp/draftmep"
DEST_DIR="/var/www/draftmep.web.id"
NGINX_SRC="$SRC_DIR/deploy/draftmep.web.id.conf"
NGINX_DST="/etc/nginx/sites-available/draftmep.web.id.conf"

echo "== [1/5] Cek source =="
if [ ! -f "$SRC_DIR/index.html" ]; then
  echo "ERROR: $SRC_DIR/index.html tidak ditemukan."
  echo "Upload dulu project ke $SRC_DIR (scp/rsync)."
  exit 1
fi

echo "== [2/5] Buat folder tujuan: $DEST_DIR =="
mkdir -p "$DEST_DIR"

echo "== [3/5] Copy file produksi (skip sampah) =="
rsync -av --delete \
  --exclude '.git/' \
  --exclude '.vscode/' \
  --exclude 'REVISI 0/' \
  --exclude 'REVISI 1/' \
  --exclude 'draftmep-web-latest/' \
  --exclude 'deploy/' \
  --exclude 'DEPLOY-VPS.md' \
  --exclude 'AGENTS.md' \
  "$SRC_DIR/" "$DEST_DIR/"

# Rapikan: file duplikat di root tidak dipakai HTML (yang dipakai css/ & js/)
# (dibiarkan saja kalau masih ragu — baris ini aman, hanya info)
if [ -f "$DEST_DIR/style.css" ] && [ -f "$DEST_DIR/css/style.css" ]; then
  echo "INFO: style.css di root diabaikan (yang dipakai css/style.css)"
fi

chown -R www-data:www-data "$DEST_DIR"
chmod -R 755 "$DEST_DIR"
echo "Isi $DEST_DIR:"
ls -lh "$DEST_DIR" | head -n 30

echo "== [4/5] Pasang Nginx server block =="
if [ -f "$NGINX_SRC" ]; then
  cp "$NGINX_SRC" "$NGINX_DST"
  ln -sf "$NGINX_DST" /etc/nginx/sites-enabled/draftmep.web.id.conf
  echo "Config terpasang: $NGINX_DST"
else
  echo "WARNING: $NGINX_SRC tidak ditemukan, lewati pasang config."
fi

echo "== [5/5] Test & reload Nginx =="
nginx -t
systemctl reload nginx

echo ""
echo "SELESAI. Selanjutnya:"
echo "  - Pastikan DNS: draftmep.web.id + www -> IP VPS ini"
echo "  - Test: curl -I http://draftmep.web.id"
echo "  - HTTPS: sudo certbot --nginx -d draftmep.web.id -d www.draftmep.web.id"
echo "  - Cek site lama + Harmes masih jalan."
