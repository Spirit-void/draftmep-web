# Upload dari Windows ke VPS via SCP (otomatis)
# Cara pakai:
#   1. Edit IP_VPS, USER, dan PATH_KEY (kalau pakai key) di bawah
#      atau isi saat ditanya.
#   2. Klik kanan > Run with PowerShell, atau:
#      powershell -ExecutionPolicy Bypass -File deploy\upload-draftmep.ps1
# Script ini TIDAK mengubah VPS — hanya upload ke /tmp/draftmep.
# Setelah itu jalankan deploy-draftmep.sh di VPS (lihat DEPLOY-VPS.md).

param(
  [string]$VpsIp = "",
  [string]$VpsUser = "root",
  [string]$KeyPath = ""
)

if ([string]::IsNullOrWhiteSpace($VpsIp)) {
  $VpsIp = Read-Host "IP VPS kamu (contoh 103.147.x.x)"
}
if ([string]::IsNullOrWhiteSpace($VpsUser)) {
  $VpsUser = Read-Host "User SSH (biasanya root)"
  if ([string]::IsNullOrWhiteSpace($VpsUser)) { $VpsUser = "root" }
}

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Write-Host "Project: $ProjectRoot" -ForegroundColor Cyan
Write-Host "Target: ${VpsUser}@${VpsIp}:/tmp/draftmep/" -ForegroundColor Cyan

# File/folder produksi yang diupload (skip sampah biar ringan & cepat)
$Items = @(
  "index.html","about.html","service.html","gallery.html","software.html",
  "animasi3d.html","calculator.html","profile.html",
  "css","js","images","about","service",
  "googlee12e11787a654582.html",
  "deploy"
)

# Pastikan folder tujuan ada
$sshBase = "ssh"
$scpBase = "scp"
if (-not [string]::IsNullOrWhiteSpace($KeyPath)) {
  $sshBase = "ssh -i `"$KeyPath`""
  $scpBase = "scp -i `"$KeyPath`""
}

Write-Host "== [1/2] Bikin folder /tmp/draftmep di VPS ==" -ForegroundColor Yellow
Invoke-Expression "$sshBase ${VpsUser}@${VpsIp} `"mkdir -p /tmp/draftmep`""
if ($LASTEXITCODE -ne 0) {
  Write-Host "Gagal SSH. Cek IP/user/password/key." -ForegroundColor Red
  exit 1
}

Write-Host "== [2/2] Upload file (ini agak lama utk images ~20MB) ==" -ForegroundColor Yellow
Push-Location $ProjectRoot
try {
  foreach ($it in $Items) {
    if (Test-Path $it) {
      Write-Host " -> $it" -ForegroundColor Green
      Invoke-Expression "$scpBase -r `"$it`" ${VpsUser}@${VpsIp}:/tmp/draftmep/"
    } else {
      Write-Host "skip (tidak ada): $it" -ForegroundColor DarkGray
    }
  }
} finally {
  Pop-Location
}

Write-Host ""
Write-Host "SELESAI UPLOAD." -ForegroundColor Green
Write-Host "Lanjut di VPS (copy-paste ini):" -ForegroundColor Yellow
Write-Host "  chmod +x /tmp/draftmep/deploy/deploy-draftmep.sh; sudo /tmp/draftmep/deploy/deploy-draftmep.sh"
Write-Host "  sudo certbot --nginx -d draftmep.web.id -d www.draftmep.web.id"
