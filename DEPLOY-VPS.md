# Deploy draftmep.web.id ke VPS (aman, tidak ganggu website lain / Harmes)

Panduan ini untuk VPS Linux (Ubuntu 22.04/24.04) dengan **Nginx**.
Web ini **statis** (HTML/CSS/JS saja) → paling ringan, tidak butuh Node/PHP/DB.

> Prinsip: tiap domain = 1 folder + 1 file Nginx sendiri.
> Jadi `draftmep.web.id` tidak akan menimpa website lama / Harmes.

---

## 0. Yang kamu butuhkan

1. Akses SSH ke VPS: `ssh root@IP_VPS` atau `ssh user@IP_VPS`
2. IP public VPS (contoh: `103.147.x.x`)
3. Domain `draftmep.web.id` sudah diarahkan (DNS) ke IP VPS:
   - Di panel domain (Niagahoster/Cloudflare/dll):
   - `A  @  → IP_VPS` (untuk draftmep.web.id)
   - `A  www → IP_VPS` (untuk www.draftmep.web.id)
4. Cek Nginx sudah jalan: `nginx -v` dan `systemctl status nginx`
5. Catat website lama & Harmes jalan di port berapa (contoh Harmes di `:3000`/`:8000`) — JANGAN ubah itu.

Cek cepat di VPS:

```bash
nginx -T | head -n 100
ss -tlnp | grep -E '80|443|3000|8000'
ls /etc/nginx/sites-enabled/
ls /var/www/
```

---

## 1. Upload file web ke VPS

Dari laptop Windows (folder project ini), upload **hanya file produksi**:

```
index.html about.html service.html gallery.html software.html
animasi3d.html calculator.html profile.html
css/ js/ images/ about/ service/
googlee12e11787a654582.html
```

JANGAN upload: `.git/ REVISI 0/ REVISI 1/ draftmep-web-latest/ .vscode/`

### Cara A — pakai SCP (paling gampang):

```powershell
# dari PowerShell, di folder project:
scp -r index.html about.html service.html gallery.html software.html animasi3d.html calculator.html profile.html css js images about service googlee12e11787a654582.html root@IP_VPS:/tmp/draftmep/
```

Lalu di VPS:

```bash
sudo mkdir -p /var/www/draftmep.web.id
sudo rsync -av --delete /tmp/draftmep/ /var/www/draftmep.web.id/
sudo chown -R www-data:www-data /var/www/draftmep.web.id
sudo chmod -R 755 /var/www/draftmep.web.id
```

### Cara B — pakai script otomatis (disarankan):

File `deploy/deploy-draftmep.sh` di repo ini bisa dijalankan **di VPS**.
Lihat langkah 3.

---

## 2. Pasang Nginx server block

File: `deploy/draftmep.web.id.conf` (sudah saya buatkan).

Di VPS:

```bash
sudo cp /tmp/draftmep/deploy/draftmep.web.id.conf /etc/nginx/sites-available/draftmep.web.id.conf
sudo ln -sf /etc/nginx/sites-available/draftmep.web.id.conf /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

Isi config sudah mencakup:
- `server_name draftmep.web.id www.draftmep.web.id`
- `root /var/www/draftmep.web.id`
- gzip + cache untuk css/js/images
- `try_files` agar `draftmep.web.id/gallery` tetap kebuka tanpa `.html` (opsional tapi enak)
- log sendiri: `/var/log/nginx/draftmep.web.id.*.log` → gampang debug tanpa campur log web lama

> Config ini TIDAK menyentuh `default` / domain lama / reverse-proxy Harmes.

---

## 3. Deploy satu perintah (kalau upload via git/scp sudah termasuk folder deploy/)

```bash
chmod +x /tmp/draftmep/deploy/deploy-draftmep.sh
sudo /tmp/draftmep/deploy/deploy-draftmep.sh
```

Script itu akan: bikin folder, copy file, set permission, pasang nginx conf, test & reload.

---

## 4. HTTPS gratis (Certbot)

Wajib, biar `https://draftmep.web.id` hijau + SEO bagus:

```bash
sudo apt update
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d draftmep.web.id -d www.draftmep.web.id
# pilih redirect (opsi 2) saat ditanya
sudo certbot renew --dry-run
```

---

## 5. Verifikasi

```bash
curl -I http://draftmep.web.id
curl -I https://draftmep.web.id
sudo nginx -T | grep -A5 draftmep
ls -lh /var/www/draftmep.web.id/
```

Buka di browser:
- https://draftmep.web.id
- https://draftmep.web.id/calculator.html
- https://draftmep.web.id/gallery.html

Cek juga website lama + Harmes masih jalan (jangan sampai down).

---

## 6. Update berikutnya (tanpa downtime)

```bash
# upload file baru ke /tmp/draftmep, lalu:
sudo rsync -av --delete --exclude 'deploy' /tmp/draftmep/ /var/www/draftmep.web.id/
sudo chown -R www-data:www-data /var/www/draftmep.web.id
# tidak perlu restart nginx untuk file statis
```

---

## Troubleshooting

| Gejala | Penyebab umum | Fix |
|---|---|---|
| Domain tidak kebuka / timeout | DNS belum propagasi atau firewall 80/443 ketutup | `nslookup draftmep.web.id`, `ufw allow 'Nginx Full'`, tunggu 5-30 mnt |
| 404 gambar padahal file ada | Nama file ada spasi/`&` (contoh `Iqbal Senior Electrical & instrument...png`) | URL-encode atau rename file jadi `iqbal-electrical.png` + update `src` di html |
| 403 Forbidden | Permission salah | `chown www-data:www-data` + `chmod 755` |
| Web lama ikut mati | Salah edit `default` / hapus symlink lama | `ls /etc/nginx/sites-enabled/` pastikan file lama masih ada, `nginx -t` lalu reload |
| Harmes bentrok | Proxy Harmes ketimpa | Config draftmep ini `server_name` spesifik → tidak akan intercept domain lain. Jangan pakai `default_server` di conf baru |

---

## Catatan file duplikat di repo kamu

- `style.css` (root) vs `css/style.css` → yang dipakai HTML adalah `css/style.css`. Yang root boleh dihapus sebelum upload biar rapi.
- `calculators.js` (root) vs `js/calculators.js` → yang dipakai `js/` (cek `calculator.html`). Yang root boleh dihapus.
- `CNAME` hanya untuk GitHub Pages, tidak dipakai di VPS (boleh ikut, tidak bahaya).
- Folder `REVISI 0/ REVISI 1/ draftmep-web-latest/` jangan diupload (bikin berat).
