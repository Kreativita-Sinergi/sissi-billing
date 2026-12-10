@echo off
:: Sekali jalan, klik kanan > Run as administrator.
::  1. Membuka port di Windows Firewall (TCP 8080 API, UDP 47900 pencarian TV)
::  2. Server otomatis menyala setiap Windows login
::  3. Backup database otomatis setiap hari jam 23:30
cd /d "%~dp0"
net session >nul 2>&1
if %errorlevel% neq 0 (
  echo Jalankan file ini dengan "Run as administrator".
  pause
  exit /b 1
)

if not exist ".env" (
  copy /y ".env.example" ".env" >nul
  echo File .env dibuat. Isi DB_PASS dengan password PostgreSQL, simpan,
  echo lalu jalankan install.bat lagi.
  notepad ".env"
  pause
  exit /b 1
)
:: Rahasia token login: diisi acak bila masih kosong atau masih contoh bawaan.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p='.env'; $c=[IO.File]::ReadAllText($p); $re='(?m)^JWT_SECRET=(ganti-dengan-string-acak-panjang)?[ \t]*(?=\r?$)'; if ($c -match $re) { $b=New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); $s=-join ($b | ForEach-Object { $_.ToString('x2') }); [IO.File]::WriteAllText($p, [regex]::Replace($c, $re, ('JWT_SECRET=' + $s))); Write-Host 'JWT_SECRET acak dibuat di .env' }"
:: Password akun awal pemilik & kasir (bukan admin123 / kasir123).
call "%~dp0set-passwords.bat" || (pause & exit /b 1)

echo [1/3] Membuka port firewall...
netsh advfirewall firewall delete rule name="Sissi Billing API" >nul 2>&1
netsh advfirewall firewall delete rule name="Sissi Billing Discovery" >nul 2>&1
netsh advfirewall firewall add rule name="Sissi Billing API" dir=in action=allow protocol=TCP localport=8080 profile=private,domain >nul
netsh advfirewall firewall add rule name="Sissi Billing Discovery" dir=in action=allow protocol=UDP localport=47900 profile=private,domain >nul

echo [2/3] Mendaftarkan server agar menyala otomatis...
schtasks /create /tn "Sissi Billing Server" /tr "wscript.exe \"%~dp0run-hidden.vbs\"" /sc onlogon /rl highest /f >nul

echo [3/3] Menjadwalkan backup harian...
schtasks /create /tn "Sissi Billing Backup" /tr "\"%~dp0backup-database.bat\" silent" /sc daily /st 23:30 /rl highest /f >nul

echo.
echo Selesai. Menyalakan server sekarang...
wscript.exe "%~dp0run-hidden.vbs"
echo Server berjalan di latar belakang. Log: %~dp0logs\server.log
echo Pastikan jaringan Wi-Fi/LAN rental diset sebagai "Private network".
pause
