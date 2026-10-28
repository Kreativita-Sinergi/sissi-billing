' Menjalankan server tanpa jendela (dipakai Task Scheduler saat Windows menyala).
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
Set shell = CreateObject("WScript.Shell")
shell.CurrentDirectory = dir
If Not fso.FolderExists(dir & "\logs") Then fso.CreateFolder(dir & "\logs")
shell.Run "cmd /c sissi-billing-server.exe >> logs\server.log 2>&1", 0, False
