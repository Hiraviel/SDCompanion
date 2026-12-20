# Creates a native Windows shortcut (.lnk) without VBS (recommended for IT compliance)
$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut((Join-Path $scriptDir "SD Companion.lnk"))
$lnk.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $scriptDir "companion.ps1")`""
$lnk.WorkingDirectory = $scriptDir
$lnk.WindowStyle = 7
$lnk.Description = "Launch SD Companion in background (F8)"
$lnk.Save()
Write-Host "Shortcut created: $(Join-Path $scriptDir "SD Companion.lnk")"
