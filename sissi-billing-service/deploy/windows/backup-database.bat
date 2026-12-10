@echo off
:: Backup database ke folder backups\ (format pg_dump custom). Backup lebih
:: dari 30 hari dihapus otomatis. Pulihkan dengan:
::   pg_restore --clean -h 127.0.0.1 -U postgres -d sissi_billing backups\FILE.backup
setlocal
cd /d "%~dp0"
for /f "usebackq eol=# tokens=1,* delims==" %%a in (".env") do set "%%a=%%b"
if "%DB_HOST%"=="" set DB_HOST=127.0.0.1
if "%DB_PORT%"=="" set DB_PORT=5432
if "%DB_NAME%"=="" set DB_NAME=sissi_billing
if "%DB_USER%"=="" set DB_USER=postgres

set PG_DUMP=
for /d %%v in ("%ProgramFiles%\PostgreSQL\*") do if exist "%%v\bin\pg_dump.exe" set "PG_DUMP=%%v\bin\pg_dump.exe"
if "%PG_DUMP%"=="" (
  echo pg_dump.exe tidak ditemukan di "%ProgramFiles%\PostgreSQL". Instal PostgreSQL dulu.
  if not "%1"=="silent" pause
  exit /b 1
)

if not exist backups mkdir backups
for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmm"') do set TS=%%i
set "PGPASSWORD=%DB_PASS%"
"%PG_DUMP%" -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -F c -f "backups\sissi_billing_%TS%.backup" %DB_NAME%
if %errorlevel% neq 0 (
  echo Backup GAGAL.
  if not "%1"=="silent" pause
  exit /b 1
)
forfiles /p backups /m *.backup /d -30 /c "cmd /c del @path" >nul 2>&1
echo Backup tersimpan: backups\sissi_billing_%TS%.backup
if not "%1"=="silent" pause
