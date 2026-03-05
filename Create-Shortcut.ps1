$WshShell = New-Object -ComObject WScript.Shell
$shortcutPath = "$env:USERPROFILE\Desktop\TEST - Winget Update.lnk"

$Shortcut = $WshShell.CreateShortcut($shortcutPath)
$Shortcut.TargetPath = "powershell.exe"
$Shortcut.Arguments = '-NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/jfeather78/winget-scripts/main/ALL-Update.ps1 | iex"'
$Shortcut.WindowStyle = 1
$Shortcut.Description = "Run Winget Update Script (General)"
$Shortcut.Save()

# Set Run as Administrator flag
$bytes = [System.IO.File]::ReadAllBytes($shortcutPath)
$bytes[0x15] = $bytes[0x15] -bor 0x20
[System.IO.File]::WriteAllBytes($shortcutPath, $bytes)

Write-Host "Shortcut created: $shortcutPath" -ForegroundColor Green
