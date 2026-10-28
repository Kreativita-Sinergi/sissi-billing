@echo off
:: Menghapus auto-start, jadwal backup, dan aturan firewall (Run as administrator).
schtasks /delete /tn "Sissi Billing Server" /f >nul 2>&1
schtasks /delete /tn "Sissi Billing Backup" /f >nul 2>&1
netsh advfirewall firewall delete rule name="Sissi Billing API" >nul 2>&1
netsh advfirewall firewall delete rule name="Sissi Billing Discovery" >nul 2>&1
taskkill /im sissi-billing-server.exe /f >nul 2>&1
echo Auto-start, backup terjadwal, dan aturan firewall sudah dihapus.
pause
