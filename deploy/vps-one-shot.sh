#!/usr/bin/env bash
# ONE-SHOT deploy draftmep.web.id di VPS (jalankan di VPS, sebagai root)
# Ini ambil source dari GitHub kamu, jadi TIDAK perlu scp dari Windows.
# Repo: https://github.com/Spirit-void/draftmep-web.git
#
# Cara pakai (copy-paste SEKALIGUS ke terminal VPS yang sudah SSH):
#   curl -sL https://raw.githubusercontent.com/Spirit-void/draftmep-web/main/deploy/vps-one-shot.sh -o /tmp/vps-one-shot.sh && chmod +x /tmp/vps-one-shot.sh && sudo /tmp/vps-one-shot.sh
#   ATAU kalau file belum di-push ke GitHub, copy isi file ini lalu paste di VPS.
set -euo pipefail

REPO_URL="https://github.com/Spirit-void/draftmep-web.git"
SRC_DIR="/opt/draftmep-web"
DEST_DIR="/var/www/draftmep.web.id"
NGINX_SRC="$SRC_DIR/deploy/draftmep.web.id.conf"
NGINX_DST="/etc/nginx/sites-available/draftmep.web.id.conf"

echo "=== [0/6] Info VPS (read-only, aman) ==="
cat /etc/os-release | head -n 3 || true
nginx -v 2>&1 || echo "WARNING: nginx belum terinstall"
echo "--- sites-enabled saat ini (JANGAN dihapus): ---"
ls -l /etc/nginx/sites-enabled/ || true
echo "--- port yang dipakai (catat Harmes!): ---"
ss -tlnp 2>/dev/null | head -n 20 || netstat -tlnp 2>/dev/null | head -n 20 || echo "(ss/netstat tidak ada)"
echo "--- /var/www saat ini: ---"
ls -lh /var/www/ || true

echo ""
echo "=== [1/6] Install kebutuhan dasar ==="
apt-get update -y
apt-get install -y git rsync nginx certbot python3-certbot-nginx || {
  echo "apt install sebagian gagal, lanjut..."
}

echo ""
echo "=== [2/6] Clone / pull source dari GitHub ==="
if [ -d "$SRC_DIR/.git" ]; then
  echo "Repo sudah ada, pull terbaru..."
  git -C "$SRC_DIR" pull --rebase --autostash || git -C "$SRC_DIR" pull || true
else
  echo "Clone baru ke $SRC_DIR..."
  rm -rf "$SRC_DIR"
  git clone --depth 1 "$REPO_URL" "$SRC_DIR"
fi
echo "Isi repo:"
ls -lh "$SRC_DIR" | head -n 30
test -f "$SRC_DIR/index.html" || { echo "ERROR: index.html tidak ketemu di $SRC_DIR. Cek branch/repo."; exit 1; }

echo ""
echo "=== [3/6] Copy file produksi ke $DEST_DIR ==="
mkdir -p "$DEST_DIR"
rsync -av --delete \
  --exclude '.git/' \
  --exclude '.vscode/' \
  --exclude 'REVISI 0/' \
  --exclude 'REVISI 1/' \
  --exclude 'draftmep-web-latest/' \
  --exclude 'deploy/' \
  --exclude 'DEPLOY-VPS.md' \
  --exclude 'AGENTS.md' \
  --exclude 'CNAME' \
  --exclude '.gitignore' \
  "$SRC_DIR/" "$DEST_DIR/"
chown -R www-data:www-data "$DEST_DIR"
chmod -R 755 "$DEST_DIR"
ls -lh "$DEST_DIR" | head -n 30

echo ""
echo "=== [4/6] Pasang Nginx server block (TIDAK ganggu site lain) ==="
if [ -f "$NGINX_SRC" ]; then
  cp "$NGINX_SRC" "$NGINX_DST"
  ln -sf "$NGINX_DST" /etc/nginx/sites-enabled/draftmep.web.id.conf
  echo "Terpasang: $NGINX_DST"
  echo "--- pastikan site lama masih ada: ---"
  ls -l /etc/nginx/sites-enabled/
else
  echo "ERROR: $NGINX_SRC tidak ditemukan. Pastikan file sudah di-push ke GitHub (folder deploy/)."
  exit 1
fi

echo ""
echo "=== [5/6] Test & reload Nginx ==="
nginx -t
systemctl reload nginx
systemctl is-active nginx --quiet && echo "nginx: ACTIVE" || echo "WARNING: nginx tidak active, cek journalctl -u nginx"

echo ""
echo "=== [6/6] DNS check (tanpa ubah apa-apa) ==="
getent hosts draftmep.web.id || echo "WARNING: draftmep.web.id belum resolve dari VPS (DNS belum propagasi?)"
curl -s -o /dev/null -w "HTTP http://draftmep.web.id -> %{http_code}\n" http://draftmep.web.id || true

echo ""
echo "=============================="
echo "SELESAI TAHAP HTTP."
echo "1. Buka http://draftmep.web.id (harus 200)"
echo "2. Kalau DNS sudah benar, lanjut HTTPS:"
echo "   sudo certbot --nginx -d draftmep.web.id -d www.draftmep.web.id"
echo "3. Cek site lama + Harmes masih jalan."
echo "=============================="
