# =============================================================================
# Winget Update Script - Core Library
# Version: 9.0
#
# This file contains all shared functions and logic.
# It is loaded by customer scripts and should NOT be run directly.
#
# Loaded by customer scripts via:
#   Invoke-Expression (Invoke-RestMethod -Uri $coreUrl -UseBasicParsing)
# =============================================================================


# =============================================================================
# FUNCTION: Verify Administrator privileges
# =============================================================================
Function Assert-Administrator {
    if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]"Administrator")) {
        Write-Host ""
        Write-Host "==================================================" -ForegroundColor Red
        Write-Host "  ERROR: Administrator privileges required" -ForegroundColor Red
        Write-Host "==================================================" -ForegroundColor Red
        Write-Host ""
        Write-Host "Right-click the shortcut and select 'Run as administrator'." -ForegroundColor Yellow
        Write-Host ""
        Read-Host "Press Enter to exit"
        Exit 1
    }
}


# =============================================================================
# FUNCTION: Find the winget executable path
# =============================================================================
Function Get-WingetPath {
    $wingetCmd = Get-Command winget -ErrorAction SilentlyContinue
    if ($wingetCmd) { return $wingetCmd.Source }

    $possiblePaths = @(
        "$env:LOCALAPPDATA\Microsoft\WindowsApps\winget.exe"
        "$env:ProgramFiles\WindowsApps\Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe\winget.exe"
        "C:\Program Files\WindowsApps\Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe\winget.exe"
    )

    foreach ($path in $possiblePaths) {
        $resolved = Get-Item $path -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($resolved) { return $resolved.FullName }
    }

    return $null
}


# =============================================================================
# FUNCTION: Check if winget is installed and return status
# =============================================================================
Function Test-Winget {
    try {
        $wingetPath = Get-WingetPath
        if ($wingetPath) {
            $version = & $wingetPath --version 2>&1
            Write-Host "Winget $version detected" -ForegroundColor Green
            Write-Host "Path: $wingetPath" -ForegroundColor DarkGray
            return @{ Installed = $true; Version = $version; Path = $wingetPath }
        }
        return @{ Installed = $false; Version = $null; Path = $null }
    } catch {
        return @{ Installed = $false; Version = $null; Path = $null }
    }
}


# =============================================================================
# FUNCTION: Install winget and its dependencies from scratch
# =============================================================================
Function Install-Winget {
    Write-Host "Winget not found. Installing winget and dependencies..." -ForegroundColor Yellow
    Write-Host ""

    try {
        Write-Host "[1/3] Installing VCLibs..." -ForegroundColor Cyan
        $vcLibsPath = "$env:TEMP\Microsoft.VCLibs.x64.14.00.Desktop.appx"
        Invoke-WebRequest -Uri "https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx" -OutFile $vcLibsPath -UseBasicParsing
        Add-AppxPackage -Path $vcLibsPath -ErrorAction SilentlyContinue

        Write-Host "[2/3] Installing UI.Xaml..." -ForegroundColor Cyan
        $xamlPath = "$env:TEMP\Microsoft.UI.Xaml.2.8.x64.appx"
        Invoke-WebRequest -Uri "https://github.com/microsoft/microsoft-ui-xaml/releases/download/v2.8.6/Microsoft.UI.Xaml.2.8.x64.appx" -OutFile $xamlPath -UseBasicParsing
        Add-AppxPackage -Path $xamlPath -ErrorAction SilentlyContinue

        Write-Host "[3/3] Installing winget (latest)..." -ForegroundColor Cyan
        $wingetInstallPath = "$env:TEMP\Microsoft.DesktopAppInstaller.msixbundle"
        Invoke-WebRequest -Uri "https://github.com/microsoft/winget-cli/releases/latest/download/Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle" -OutFile $wingetInstallPath -UseBasicParsing
        Add-AppxPackage -Path $wingetInstallPath -ForceApplicationShutdown

        Write-Host "Cleaning up..." -ForegroundColor DarkGray
        Remove-Item $vcLibsPath, $xamlPath, $wingetInstallPath -Force -ErrorAction SilentlyContinue

        $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                    [System.Environment]::GetEnvironmentVariable("Path", "User")
        Start-Sleep -Seconds 5

        Write-Host "[OK] Winget installed successfully!" -ForegroundColor Green
        return $true
    } catch {
        Write-Host "[FAIL] Failed to install winget: $_" -ForegroundColor Red
        return $false
    }
}


# =============================================================================
# FUNCTION: Run winget with live output and timeout
#           Used for: winget upgrade --all
# =============================================================================
Function Invoke-WingetLive {
    param(
        [string]$WingetPath,
        [string]$Arguments,
        [int]$TimeoutSeconds = 600
    )

    $pinfo = New-Object System.Diagnostics.ProcessStartInfo
    $pinfo.FileName = $WingetPath
    $pinfo.Arguments = $Arguments
    $pinfo.UseShellExecute = $false
    $pinfo.CreateNoWindow = $false

    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $pinfo
    $process.Start() | Out-Null
    $completed = $process.WaitForExit($TimeoutSeconds * 1000)

    if (-not $completed) { $process.Kill() }

    return @{
        ExitCode = if ($completed) { $process.ExitCode } else { -1 }
        TimedOut = -not $completed
    }
}


# =============================================================================
# FUNCTION: Run winget with captured output and timeout
#           Used for: individual app installs
# =============================================================================
Function Invoke-WingetCapture {
    param(
        [string]$WingetPath,
        [string]$Arguments,
        [int]$TimeoutSeconds = 300
    )

    $pinfo = New-Object System.Diagnostics.ProcessStartInfo
    $pinfo.FileName = $WingetPath
    $pinfo.Arguments = $Arguments
    $pinfo.RedirectStandardOutput = $true
    $pinfo.RedirectStandardError = $true
    $pinfo.UseShellExecute = $false
    $pinfo.CreateNoWindow = $false

    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $pinfo
    $process.Start() | Out-Null

    $stdout = $process.StandardOutput.ReadToEndAsync()
    $stderr = $process.StandardError.ReadToEndAsync()
    $completed = $process.WaitForExit($TimeoutSeconds * 1000)

    if ($completed) {
        $out = $stdout.Result
        $err = $stderr.Result
        if ($out) { Write-Host $out }
        if ($err) { Write-Host $err -ForegroundColor Yellow }
        return @{ ExitCode = $process.ExitCode; TimedOut = $false }
    } else {
        $process.Kill()
        return @{ ExitCode = -1; TimedOut = $true }
    }
}


# =============================================================================
# FUNCTION: Run winget upgrade --all with live output
# =============================================================================
Function Update-AllApps {
    param([string]$WingetPath)

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "  Updating All Installed Applications" -ForegroundColor Cyan
    Write-Host "  Timeout: 10 minutes" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "This may take several minutes..." -ForegroundColor DarkGray
    Write-Host "----------------------------------------" -ForegroundColor DarkGray

    $result = Invoke-WingetLive -WingetPath $WingetPath `
        -Arguments "upgrade --all --include-unknown --accept-source-agreements --accept-package-agreements" `
        -TimeoutSeconds 600

    Write-Host "----------------------------------------" -ForegroundColor DarkGray

    if ($result.TimedOut) {
        Write-Host ""
        Write-Host "[TIMEOUT] Upgrade --all timed out after 10 minutes - continuing..." -ForegroundColor Magenta
    } elseif ($result.ExitCode -eq 0 -or $result.ExitCode -eq -1978335189 -or $result.ExitCode -eq -1978335212) {
        Write-Host ""
        Write-Host "[OK] All application updates completed!" -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "[!] Upgrade --all finished with exit code: $($result.ExitCode)" -ForegroundColor Yellow
        Write-Host "Some updates may have been skipped - continuing..." -ForegroundColor DarkGray
    }

    return $result
}


# =============================================================================
# FUNCTION: Update Microsoft 365 / Office (Click-to-Run)
# =============================================================================
Function Update-Office365 {
    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "  Checking Microsoft 365 / Office Updates" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host ""

    $officePath = "C:\Program Files\Common Files\Microsoft Shared\ClickToRun\OfficeC2RClient.exe"

    if (Test-Path $officePath) {
        try {
            Write-Host "Running Office update (update window will appear if updates are available)..." -ForegroundColor Yellow
            $process = Start-Process -FilePath $officePath `
                -ArgumentList "/update user displaylevel=true forceappshutdown=false" `
                -PassThru -Wait

            if ($process.ExitCode -eq 0) {
                Write-Host "[OK] Office update completed successfully!" -ForegroundColor Green
            } else {
                Write-Host "[OK] Office update returned code $($process.ExitCode) (may already be current)" -ForegroundColor Yellow
            }
        } catch {
            Write-Host "[!] Failed to run Office update: $_" -ForegroundColor Red
        }
    } else {
        Write-Host "Office Click-to-Run not found - skipping" -ForegroundColor DarkGray
    }
}


# =============================================================================
# MAIN ENTRY POINT
# Called by customer scripts after defining $apps and loading this file.
#
# Usage:
#   Start-WingetUpdate -Apps $apps -CustomerName "Aiyana"
# =============================================================================
Function Start-WingetUpdate {
    param(
        [string[]]$Apps,
        [string]$CustomerName = "General"
    )

    Assert-Administrator

    # Log always goes to TEMP (no local script path when running from GitHub)
    $logPath = "$env:TEMP\WingetUpdate_${CustomerName}_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
    Start-Transcript -Path $logPath -ErrorAction SilentlyContinue

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "  Winget Update Script  v9.0" -ForegroundColor Cyan
    Write-Host "  Profile  : $CustomerName" -ForegroundColor Cyan
    Write-Host "  Started  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Cyan
    Write-Host "  Log      : $logPath" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host ""

    # ----------------------------------------------------------
    # STEP 1: Check / install winget
    # ----------------------------------------------------------
    Write-Host "STEP 1: Checking for winget..." -ForegroundColor Cyan
    Write-Host ""

    $wingetStatus = Test-Winget

    if (-not $wingetStatus.Installed) {
        $installed = Install-Winget
        if (-not $installed) {
            Write-Host "Cannot proceed without winget." -ForegroundColor Red
            Stop-Transcript -ErrorAction SilentlyContinue
            Read-Host "Press Enter to exit"
            Exit 1
        }
        $wingetStatus = Test-Winget
        if (-not $wingetStatus.Installed) {
            Write-Host "Winget still not found after installation." -ForegroundColor Red
            Stop-Transcript -ErrorAction SilentlyContinue
            Read-Host "Press Enter to exit"
            Exit 1
        }
    }

    $wingetPath = $wingetStatus.Path
    Write-Host ""

    # ----------------------------------------------------------
    # STEP 2: Install / update apps from this profile's list
    # (Done first - targeted apps like Adobe Reader need to be
    # current before upgrade --all runs, otherwise winget will
    # re-download the full installer again via the CDN.)
    # ----------------------------------------------------------
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "  STEP 2: Installing Profile Applications" -ForegroundColor Cyan
    Write-Host "  Apps: $($Apps.Count)  |  Timeout: 5 min each" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host ""

    $total        = $Apps.Count
    $current      = 0
    $successCount = 0
    $failCount    = 0
    $timeoutCount = 0
    $results      = @()

    foreach ($app in $Apps) {
        $current++
        Write-Host "[$current/$total] $app" -ForegroundColor Green
        Write-Host "----------------------------------------" -ForegroundColor DarkGray

        $startTime = Get-Date
        $result = Invoke-WingetCapture -WingetPath $wingetPath `
            -Arguments "install -e --id $app --accept-source-agreements --accept-package-agreements" `
            -TimeoutSeconds 300
        $duration = [math]::Round(((Get-Date) - $startTime).TotalSeconds, 0)

        Write-Host ""

        if ($result.TimedOut) {
            Write-Host "[TIMEOUT] Timed out after 5 minutes (${duration}s) - skipping" -ForegroundColor Magenta
            $timeoutCount++
            $results += [PSCustomObject]@{ App = $app; Status = "Timed Out"; Duration = $duration }
        } elseif ($result.ExitCode -eq 0) {
            Write-Host "[OK] Installed/updated successfully (${duration}s)" -ForegroundColor Green
            $successCount++
            $results += [PSCustomObject]@{ App = $app; Status = "Success"; Duration = $duration }
        } elseif ($result.ExitCode -eq -1978335189 -or $result.ExitCode -eq -1978335212) {
            Write-Host "[OK] Already up to date (${duration}s)" -ForegroundColor Cyan
            $successCount++
            $results += [PSCustomObject]@{ App = $app; Status = "Current"; Duration = $duration }
        } else {
            Write-Host "[FAIL] Failed (exit code: $($result.ExitCode)) (${duration}s)" -ForegroundColor Red
            $failCount++
            $results += [PSCustomObject]@{ App = $app; Status = "Failed"; Duration = $duration }
        }

        Write-Host ""
    }

    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "  Profile App Summary" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "Total: $total  |  OK: $successCount  |  Failed: $failCount  |  Timed out: $timeoutCount" -ForegroundColor White
    Write-Host ""

    if ($failCount -gt 0) {
        Write-Host "Failed apps:" -ForegroundColor Red
        $results | Where-Object { $_.Status -eq "Failed" } | ForEach-Object {
            Write-Host "  - $($_.App)" -ForegroundColor Red
        }
        Write-Host ""
    }

    if ($timeoutCount -gt 0) {
        Write-Host "Timed out apps:" -ForegroundColor Magenta
        $results | Where-Object { $_.Status -eq "Timed Out" } | ForEach-Object {
            Write-Host "  - $($_.App)" -ForegroundColor Magenta
        }
        Write-Host ""
    }

    # ----------------------------------------------------------
    # STEP 3: Upgrade everything else
    # ----------------------------------------------------------
    Write-Host "STEP 3: Running winget upgrade --all..." -ForegroundColor Cyan
    Update-AllApps -WingetPath $wingetPath
    Write-Host ""

    # ----------------------------------------------------------
    # STEP 4: Microsoft 365 / Office
    # ----------------------------------------------------------
    Write-Host "STEP 4: Checking Microsoft 365 / Office..." -ForegroundColor Cyan
    Update-Office365

    # ----------------------------------------------------------
    # Done
    # ----------------------------------------------------------
    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "  All Done!" -ForegroundColor Cyan
    Write-Host "  Finished : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Cyan
    Write-Host "  Log      : $logPath" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host ""

    Stop-Transcript -ErrorAction SilentlyContinue

    Write-Host "Press any key to exit..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}
