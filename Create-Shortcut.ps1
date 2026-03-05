$WshShell = New-Object -ComObject WScript.Shell
$baseUrl = "https://raw.githubusercontent.com/jfeather78/winget-scripts/main"
$shortcutDir = "C:\Users\localadmin\Desktop\customer-script-shortcuts"

if (-not (Test-Path $shortcutDir)) {
    New-Item -ItemType Directory -Path $shortcutDir | Out-Null
}

$shortcuts = @(
    @{ Name = "Winget Update - ALL (General)"; Script = "ALL-Update.ps1" }
    @{ Name = "Winget Update - Aiyana";        Script = "customers/Aiyana.ps1" }
    @{ Name = "Winget Update - Branson";       Script = "customers/Branson.ps1" }
    @{ Name = "Winget Update - CoreMetal";     Script = "customers/CoreMetal.ps1" }
    @{ Name = "Winget Update - Jordan";        Script = "customers/Jordan.ps1" }
    @{ Name = "Winget Update - Karen";         Script = "customers/Karen.ps1" }
    @{ Name = "Winget Update - Mario";         Script = "customers/Mario.ps1" }
    @{ Name = "Winget Update - TruCore";       Script = "customers/TruCore.ps1" }
)

foreach ($s in $shortcuts) {
    $shortcutPath = "$shortcutDir\$($s.Name).lnk"

    $Shortcut = $WshShell.CreateShortcut($shortcutPath)
    $Shortcut.TargetPath  = "powershell.exe"
    $Shortcut.Arguments   = "-NoProfile -ExecutionPolicy Bypass -Command `"irm $baseUrl/$($s.Script) | iex`""
    $Shortcut.WindowStyle = 1
    $Shortcut.Save()

    # Set Run as Administrator flag
    $bytes = [System.IO.File]::ReadAllBytes($shortcutPath)
    $bytes[0x15] = $bytes[0x15] -bor 0x20
    [System.IO.File]::WriteAllBytes($shortcutPath, $bytes)

    Write-Host "Created: $($s.Name)" -ForegroundColor Green
}

Write-Host ""
Write-Host "All shortcuts created in: $shortcutDir" -ForegroundColor Cyan
