# Rakit Setup-Sissi-Billing-Server.exe di Windows (dipakai GitHub Actions;
# bisa juga dijalankan manual). Butuh: Go, Node.js, Inno Setup 6.5+.
#
#   pwsh deploy/windows/installer/build.ps1            (dari folder sissi-billing-service)
#
# Hasil: dist/Setup-Sissi-Billing-Server.exe
$ErrorActionPreference = 'Stop'
Set-Location (Resolve-Path "$PSScriptRoot/../../..")
$root = Get-Location
$web = if ($env:WEB_REPO) { $env:WEB_REPO } else { Join-Path $root '../sissi-billing-web' }
$inst = Join-Path $root 'deploy/windows/installer'
$stage = Join-Path $inst 'stage'
$cache = Join-Path $root '.cache/installer'

# PostgreSQL bawaan (binary resmi EnterpriseDB). Ganti versi = ganti hash.
$pgVersion = '17.7-1'
$pgSha256 = '2aacc055d9bac49763ac0164759c13866bc0235123d7ffdbb6a6aaa20dc25d9a'

$build = (git rev-parse --short HEAD).Trim()
$version = '1.1.0'
$appVersion = "$version+$build"

Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $stage, $cache, (Join-Path $root 'dist') | Out-Null

Write-Host "== Server & tray ($appVersion)"
$env:GOOS = 'windows'; $env:GOARCH = 'amd64'; $env:CGO_ENABLED = '0'
go build -trimpath -ldflags "-s -w -X main.AppVersion=$appVersion" -o "$stage/sissi-billing-server.exe" .
if ($LASTEXITCODE) { throw 'go build server gagal' }
go build -trimpath -ldflags '-s -w -H windowsgui' -o "$stage/sissi-billing-tray.exe" ./cmd/sissi-tray
if ($LASTEXITCODE) { throw 'go build tray gagal' }
Remove-Item Env:GOOS, Env:GOARCH, Env:CGO_ENABLED

Write-Host '== Kasir web'
Push-Location $web
if (-not (Test-Path node_modules)) { npm ci; if ($LASTEXITCODE) { throw 'npm ci gagal' } }
# Tanpa VITE_API_URL: kasir memakai server yang menyajikannya (localhost / IP LAN).
$env:VITE_API_URL = ''
npx vite build --outDir "$stage/web" --emptyOutDir
if ($LASTEXITCODE) { throw 'build web gagal' }
Pop-Location

Write-Host "== PostgreSQL $pgVersion"
$pgZip = Join-Path $cache "postgresql-$pgVersion.zip"
if (-not (Test-Path $pgZip) -or (Get-FileHash $pgZip -Algorithm SHA256).Hash -ne $pgSha256.ToUpper()) {
  Invoke-WebRequest "https://get.enterprisedb.com/postgresql/postgresql-$pgVersion-windows-x64-binaries.zip" -OutFile $pgZip
}
if ((Get-FileHash $pgZip -Algorithm SHA256).Hash -ne $pgSha256.ToUpper()) { throw 'Hash PostgreSQL tidak cocok' }
$pgTmp = Join-Path $cache 'pg-extract'
Remove-Item -Recurse -Force $pgTmp -ErrorAction SilentlyContinue
Expand-Archive $pgZip $pgTmp
# Yang dibutuhkan server saja (tanpa pgAdmin, dokumentasi, header).
New-Item -ItemType Directory -Force "$stage/pgsql" | Out-Null
foreach ($d in 'bin', 'lib', 'share') { Copy-Item -Recurse "$pgTmp/pgsql/$d" "$stage/pgsql/$d" }
Remove-Item -Recurse -Force $pgTmp

Write-Host '== Visual C++ runtime'
$vc = Join-Path $stage 'vc_redist.x64.exe'
Invoke-WebRequest 'https://aka.ms/vs/17/release/vc_redist.x64.exe' -OutFile $vc
$sig = Get-AuthenticodeSignature $vc
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { throw 'Tanda tangan vc_redist tidak valid' }

Write-Host '== Inno Setup'
$iscc = (Get-Command iscc.exe -ErrorAction SilentlyContinue).Source
if (-not $iscc) { $iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" }
& $iscc /Q "/DAppVersion=$version" "/DAppBuild=$build" (Join-Path $inst 'sissi-billing.iss')
if ($LASTEXITCODE) { throw 'iscc gagal' }
$out = Join-Path $root 'dist/Setup-Sissi-Billing-Server.exe'
Write-Host ("== Selesai: $out ({0:N0} MB)" -f ((Get-Item $out).Length / 1MB))
