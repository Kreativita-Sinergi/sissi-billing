@echo off
:: Dipanggil install.bat. Meminta password akun awal (pemilik "admin" dan kasir
:: "kasir") lalu menyimpannya ke .env sebagai SEED_OWNER_PASSWORD /
:: SEED_KASIR_PASSWORD. Server memakainya saat database masih kosong, jadi
:: instalasi baru tidak pernah memakai password bawaan admin123 / kasir123.
:: Dilewati bila keduanya sudah terisi di .env.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$c=[IO.File]::ReadAllText('.env'); if ($c -match '(?m)^SEED_OWNER_PASSWORD=[^\r\n]*\S' -and $c -match '(?m)^SEED_KASIR_PASSWORD=[^\r\n]*\S') { exit 0 } else { exit 1 }"
if not errorlevel 1 exit /b 0

echo.
echo Buat password akun awal Sissi Billing (minimal 6 karakter, tanpa tanda ').
echo Hanya dipakai bila database masih kosong. Bisa diganti lagi di aplikasi.
set /a TRIES=0
:ask
set /a TRIES+=1
if %TRIES% gtr 3 (
  echo Password tidak disimpan. Jalankan install.bat lagi.
  exit /b 1
)
set "SEED_OWNER_PASSWORD="
set "SEED_KASIR_PASSWORD="
set /p "SEED_OWNER_PASSWORD=Password pemilik (login: admin): "
set /p "SEED_KASIR_PASSWORD=Password kasir  (login: kasir): "
powershell -NoProfile -ExecutionPolicy Bypass -Command "$weak='admin123','kasir123','123456','1234567','12345678','password','admin','kasir','qwerty'; $o=$env:SEED_OWNER_PASSWORD; $k=$env:SEED_KASIR_PASSWORD; foreach ($v in @($o,$k)) { if ([string]::IsNullOrWhiteSpace($v) -or $v.Length -lt 6) { Write-Host 'Password minimal 6 karakter. Ulangi.'; exit 1 }; if ($v.Contains([char]39)) { Write-Host 'Password tidak boleh berisi tanda kutip satu. Ulangi.'; exit 1 }; if ($weak -contains $v.ToLower()) { Write-Host 'Password terlalu mudah ditebak. Ulangi.'; exit 1 } }; $p='.env'; $c=[IO.File]::ReadAllText($p); foreach ($e in @(@('SEED_OWNER_PASSWORD',$o),@('SEED_KASIR_PASSWORD',$k))) { $line=$e[0] + '=' + [char]39 + $e[1] + [char]39; $re='(?m)^#?[ \t]*' + $e[0] + '=[^\r\n]*'; if ($c -match $re) { $c=([regex]$re).Replace($c, { param($m) $line }, 1) } else { $c=$c.TrimEnd() + [Environment]::NewLine + $line + [Environment]::NewLine } }; [IO.File]::WriteAllText($p, $c); Write-Host 'Password akun awal disimpan di .env'"
if errorlevel 1 goto ask
set "SEED_OWNER_PASSWORD="
set "SEED_KASIR_PASSWORD="
exit /b 0
