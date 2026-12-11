; Installer server lokal Sissi Billing untuk Windows 10/11 64-bit.
; Satu berkas Setup: server + kasir web + PostgreSQL bawaan + ikon tray.
;
; Dirakit oleh .github/workflows/server-installer.yml (atau build.ps1 di
; folder ini) — butuh folder stage\ berisi:
;   sissi-billing-server.exe, sissi-billing-tray.exe, web\, pgsql\{bin,lib,share},
;   vc_redist.x64.exe
; iscc /DAppVersion=1.2.3 /DAppBuild=abc1234 sissi-billing.iss

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef AppBuild
  #define AppBuild "dev"
#endif
#define AppName "Sissi Billing Server"
#define DataDir "{commonappdata}\Sissi Billing"

[Setup]
AppId={{6C1C8E0A-5B7B-4E59-9A4B-5155C1B111A0}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion} ({#AppBuild})
AppPublisher=Kreativita Sinergi
AppPublisherURL=https://billing.sissi.id
AppSupportURL=https://billing.sissi.id/panduan
DefaultDirName={autopf}\Sissi Billing
DisableProgramGroupPage=yes
DisableDirPage=auto
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
PrivilegesRequired=admin
WizardStyle=modern
SetupIconFile=sissi.ico
UninstallDisplayIcon={app}\sissi-billing-tray.exe
OutputDir=..\..\..\dist
OutputBaseFilename=Setup-Sissi-Billing-Server
Compression=lzma2/ultra64
SolidCompression=yes
CloseApplications=no
RestartApplications=no

[Languages]
Name: "id"; MessagesFile: "Indonesian.isl"

[Tasks]
Name: "desktopicon"; Description: "Buat ikon ""Kasir Sissi Billing"" di desktop"

[Files]
Source: "stage\sissi-billing-server.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "stage\sissi-billing-tray.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "stage\web\*"; DestDir: "{app}\web"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "stage\pgsql\*"; DestDir: "{app}\pgsql"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "stage\vc_redist.x64.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall; Check: NeedsVCRedist

[InstallDelete]
; Kasir web versi lama: nama berkas aset berganti tiap build.
Type: filesandordirs; Name: "{app}\web"

[Icons]
Name: "{autodesktop}\Kasir Sissi Billing"; Filename: "http://localhost:8080"; IconFilename: "{app}\sissi-billing-tray.exe"; Tasks: desktopicon
Name: "{autoprograms}\Sissi Billing\Kasir Sissi Billing"; Filename: "http://localhost:8080"; IconFilename: "{app}\sissi-billing-tray.exe"
Name: "{autoprograms}\Sissi Billing\Sissi Billing (status server)"; Filename: "{app}\sissi-billing-tray.exe"
Name: "{autoprograms}\Sissi Billing\Folder backup"; Filename: "{#DataDir}\backups"
Name: "{commonstartup}\Sissi Billing"; Filename: "{app}\sissi-billing-tray.exe"

[Run]
Filename: "{tmp}\vc_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Memasang Microsoft Visual C++ Runtime…"; Flags: waituntilterminated; Check: NeedsVCRedist
Filename: "{app}\sissi-billing-tray.exe"; Flags: nowait runasoriginaluser
Filename: "http://localhost:8080"; Description: "Buka kasir sekarang"; Flags: postinstall shellexec nowait skipifsilent runasoriginaluser

[UninstallRun]
Filename: "{cmd}"; Parameters: "/c taskkill /im sissi-billing-tray.exe /f"; Flags: runhidden; RunOnceId: "StopTray"
Filename: "{app}\sissi-billing-server.exe"; Parameters: "uninstall --data ""{#DataDir}"" --pgsql ""{app}\pgsql"""; Flags: runhidden waituntilterminated; RunOnceId: "RemoveServices"

[Messages]
id.FinishedLabel=Sissi Billing sudah terpasang dan berjalan otomatis setiap komputer dinyalakan.%n%nKasir: http://localhost:8080 (ikon "Kasir Sissi Billing" di desktop). Alamat untuk TV, PC warnet, dan HP kasir ada di ikon Sissi Billing di pojok kanan bawah layar.

[Code]
var
  PasswordPage: TInputQueryWizardPage;

function DataDir: String;
begin
  Result := ExpandConstant('{#DataDir}');
end;

{ Instalasi baru = belum ada .env (berisi password database). Pembaruan
  memakai data & password yang sudah ada. }
function IsFreshInstall: Boolean;
begin
  Result := not FileExists(DataDir + '\.env');
end;

function NeedsVCRedist: Boolean;
var
  Installed: Cardinal;
begin
  Result := not (RegQueryDWordValue(HKLM64, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64', 'Installed', Installed) and (Installed = 1));
end;

procedure InitializeWizard;
begin
  PasswordPage := CreateInputQueryPage(wpSelectTasks,
    'Password akun', 'Buat password untuk masuk ke kasir.',
    'Akun "admin" untuk pemilik (bisa semua: laporan, harga, pengguna). Akun "kasir" untuk karyawan. ' +
    'Minimal 6 karakter. Catat baik-baik — bisa diganti nanti di menu Pengguna.');
  PasswordPage.Add('Password admin (pemilik):', True);
  PasswordPage.Add('Ulangi password admin:', True);
  PasswordPage.Add('Password kasir:', True);
  PasswordPage.Add('Ulangi password kasir:', True);
  { Pemasangan diam (/VERYSILENT) memberi password lewat /OWNERPASS=… /KASIRPASS=… }
  PasswordPage.Values[0] := ExpandConstant('{param:OWNERPASS|}');
  PasswordPage.Values[1] := PasswordPage.Values[0];
  PasswordPage.Values[2] := ExpandConstant('{param:KASIRPASS|}');
  PasswordPage.Values[3] := PasswordPage.Values[2];
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = PasswordPage.ID) and not IsFreshInstall;
end;

function WeakPassword(const P: String): Boolean;
begin
  Result := (Length(P) < 6) or (CompareText(P, 'admin123') = 0) or (CompareText(P, 'kasir123') = 0);
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID <> PasswordPage.ID then Exit;
  if WeakPassword(PasswordPage.Values[0]) or WeakPassword(PasswordPage.Values[2]) then begin
    SuppressibleMsgBox('Password minimal 6 karakter dan bukan admin123 / kasir123.', mbError, MB_OK, IDOK);
    Result := False;
  end else if PasswordPage.Values[0] <> PasswordPage.Values[1] then begin
    SuppressibleMsgBox('Ulangi password admin tidak sama.', mbError, MB_OK, IDOK);
    Result := False;
  end else if PasswordPage.Values[2] <> PasswordPage.Values[3] then begin
    SuppressibleMsgBox('Ulangi password kasir tidak sama.', mbError, MB_OK, IDOK);
    Result := False;
  end else if Pos(#10, PasswordPage.Values[0] + PasswordPage.Values[2]) > 0 then
    Result := False;
end;

{ Pembaruan: hentikan server, database, dan ikon tray supaya berkasnya bisa
  diganti. Layanan dinyalakan lagi oleh "install" di akhir. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Code: Integer;
begin
  Exec(ExpandConstant('{cmd}'), '/c taskkill /im sissi-billing-tray.exe /f', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Exec(ExpandConstant('{sys}\net.exe'), 'stop SissiBilling', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Exec(ExpandConstant('{sys}\net.exe'), 'stop SissiBillingDB', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Result := '';
end;

function TailOf(const FileName: String): String;
var
  Lines: TArrayOfString;
  I, From: Integer;
begin
  Result := '';
  if not LoadStringsFromFile(FileName, Lines) then Exit;
  From := GetArrayLength(Lines) - 12;
  if From < 0 then From := 0;
  for I := From to GetArrayLength(Lines) - 1 do
    Result := Result + Lines[I] + #13#10;
end;

{ Langkah utama: database, konfigurasi, firewall, layanan Windows. }
procedure CurStepChanged(CurStep: TSetupStep);
var
  Seed: TArrayOfString;
  SeedFile, LogFile, Params, Owner, Kasir: String;
  Code: Integer;
begin
  if CurStep <> ssPostInstall then Exit;
  ForceDirectories(DataDir + '\logs');
  LogFile := DataDir + '\logs\install.log';
  Params := 'install --data "' + DataDir + '" --pgsql "' + ExpandConstant('{app}\pgsql') + '"';
  Owner := PasswordPage.Values[0];
  Kasir := PasswordPage.Values[2];
  if IsFreshInstall and (Owner <> '') and (Kasir <> '') then begin
    SeedFile := ExpandConstant('{tmp}\akun.txt');
    SetArrayLength(Seed, 2);
    Seed[0] := Owner;
    Seed[1] := Kasir;
    SaveStringsToUTF8File(SeedFile, Seed, False);
    Params := Params + ' --seed-file "' + SeedFile + '"';
  end;
  WizardForm.StatusLabel.Caption := 'Menyiapkan database dan menyalakan server… (bisa 1–2 menit)';
  WizardForm.ProgressGauge.Style := npbstMarquee;
  try
    Exec(ExpandConstant('{cmd}'), '/c ""' + ExpandConstant('{app}\sissi-billing-server.exe') + '" ' + Params + ' > "' + LogFile + '" 2>&1"',
      ExpandConstant('{app}'), SW_HIDE, ewWaitUntilTerminated, Code);
  finally
    WizardForm.ProgressGauge.Style := npbstNormal;
    if SeedFile <> '' then DeleteFile(SeedFile);
  end;
  if Code <> 0 then
    SuppressibleMsgBox('Server belum berhasil dinyalakan.' + #13#10#13#10 + TailOf(LogFile) + #13#10 +
      'Log lengkap: ' + LogFile + #13#10 + 'Coba jalankan Setup ini lagi, atau kirim berkas log ke dukungan Sissi.',
      mbError, MB_OK, IDOK);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if (CurUninstallStep = usPostUninstall) and not UninstallSilent then
    MsgBox('Sissi Billing sudah dicopot.' + #13#10#13#10 +
      'Data rental (database, backup) TIDAK dihapus dan tetap ada di:' + #13#10 + DataDir + #13#10#13#10 +
      'Pasang lagi kapan saja, datanya langsung dipakai kembali.', mbInformation, MB_OK);
end;
