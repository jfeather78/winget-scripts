# =============================================================================
# Winget Update Script - General / All Apps
# =============================================================================
# Use this on any machine where you want the standard full toolkit.
# Comment/uncomment apps in the list below as needed.
#
# Shortcut target (set shortcut to "Run as administrator"):
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/jfeather78/winget-scripts/main/ALL-Update.ps1 | iex"
# =============================================================================

$CustomerName = "General"

$apps = @(
# Always Install
    "7zip.7zip"
    "Google.Chrome"
    "Mozilla.Firefox"
   # "Mozilla.Thunderbird"
    "Microsoft.Edge"
    "Microsoft.Teams"
    "Microsoft.OneDrive"
    "Microsoft.PowerShell"
    "Klocman.BulkCrapUninstaller"
    "Notepad++.Notepad++"
    "BleachBit.BleachBit"
    "JAMSoftware.TreeSize.Free"
    "Greenshot.Greenshot"
    "VideoLAN.VLC"
# Documents
   # "Adobe.Acrobat.Reader.64-bit"
   # "Foxit.FoxitReader"
   # "TheDocumentFoundation.LibreOffice"
   # "Zoom.Zoom"
# Utilities
   # "GlavSoft.TightVNC"
   # "tailscale.tailscale"
   # "NoMachine.NoMachine"
   # "Dell.CommandUpdate.Universal"
   # "voidtools.Everything"
   # "qBittorrent.qBittorrent"
   # "Sysinternals.SysinternalsSuite"
   # "Microsoft.SysinternalsAutoruns"
   # "Microsoft.SysinternalsProcessExplorer"
   # "Microsoft.SysinternalsProcessMonitor"
   # "Microsoft.VisualStudioCode"
   # "VSCodium.VSCodium"
   # "PowerSoftware.AnyBurn"
   # "RARLab.WinRAR"
   # "MartiCliment.UniGetUI"
   # "CodeSector.TeraCopy"
   # "Alacritty.Alacritty"
   # "PuTTY.PuTTY"
   # "TTYPlus.MTPutty"
   # "Rem0o.FanControl"
   # "BornToBeRoot.NETworkManager"
# Audio / Video / Image Editing
   # "Audacity.Audacity"
   # "OBSProject.OBSStudio"
   # "OpenMedia.4KVideoDownloader"
   # "HandBrake.HandBrake"
   # "GIMP.GIMP"
   # "Inkscape.Inkscape"
   # "KDE.Krita"
   # "KDE.Kdenlive"
# Browsers
   # "Hibbiki.Chromium"
   # "eloston.ungoogled-chromium"
   # "Mozilla.Firefox.ESR"
   # "Waterfox.Waterfox"
   # "MoonchildProductions.PaleMoon"
   # "Brave.Brave"
   # "VivaldiTechnologies.Vivaldi"
# Gaming
   # "Discord.Discord"
   # "Valve.Steam"
   # "EpicGames.EpicGamesLauncher"
   # "GOG.Galaxy"
   # "Ubisoft.Connect"
   # "Rockstar.GamesLauncher"
   # "Blizzard.BattleNet"
   # "EA.EADesktop"
)

# =============================================================================
# Load core script from GitHub and run
# UPDATE: Replace jfeather78 with your GitHub username after repo is created
# =============================================================================
$coreUrl = "https://raw.githubusercontent.com/jfeather78/winget-scripts/main/core.ps1"

try {
    Invoke-Expression (Invoke-RestMethod -Uri $coreUrl -UseBasicParsing)
} catch {
    Write-Host ""
    Write-Host "Failed to load core script from GitHub." -ForegroundColor Red
    Write-Host "URL: $coreUrl" -ForegroundColor Yellow
    Write-Host "Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Check your internet connection and that the repo is public." -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    Exit 1
}

Start-WingetUpdate -Apps $apps -CustomerName $CustomerName
