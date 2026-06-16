# Requires -Version 5.1
<#
.SYNOPSIS
    devsnap.ps1 - Windows Development Environment Replicator
.DESCRIPTION
    A self-contained PowerShell script that captures and restores your Windows development
    environment. It packages installed Winget, Chocolatey, and Scoop packages, along with
    VS Code extensions, directly into the script file itself. Copy this single file to a
    new Windows machine to replicate your setup.
.PARAMETER Backup
    Gathers installed applications and extensions, then writes them back into this file.
.PARAMETER Restore
    Installs all package managers, packages, and extensions saved in this file.
.PARAMETER Show
    Displays the currently embedded backup data.
.PARAMETER Force
    Skips interactive prompts and confirmations during restore.
.EXAMPLE
    .\devsnap.ps1 -Backup
    .\devsnap.ps1 -Restore
#>

param(
    [switch]$Backup,
    [switch]$Restore,
    [switch]$Show,
    [switch]$Clear,
    [switch]$Force,
    [switch]$Help
)

# â”€â”€â”€ DEVSNAP DATA REGION â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# DO NOT MANUALLY EDIT THE DATA BLOCK BELOW. IT IS UPDATED AUTOMATICALLY BY -Backup.
# <DEVSNAP_DATA_START>
$BackupDataB64 = ""
# <DEVSNAP_DATA_END>
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

# â”€â”€â”€ ANSI COLORS AND STYLING â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
$ESC = [char]27
$C_Cyan = "$ESC[36m"
$C_Green = "$ESC[32m"
$C_Yellow = "$ESC[33m"
$C_Red = "$ESC[31m"
$C_Magenta = "$ESC[35m"
$C_Gray = "$ESC[90m"
$C_Bold = "$ESC[1m"
$C_Reset = "$ESC[0m"

function Write-Header ($text) {
    Write-Host ""
    Write-Host "$C_Bold$C_Cyan==== $text ====$C_Reset"
}

function Write-Success ($text) {
    Write-Host "$C_Green[OK] $text$C_Reset"
}

# Explicitly named function to avoid conflict with default formatting
function Write-InfoLog ($text) {
    Write-Host "$C_Cyan[i] $text$C_Reset"
}

function Write-WarningMsg ($text) {
    Write-Host "$C_Yellow[!] $text$C_Reset"
}

function Write-ErrorMsg ($text) {
    Write-Host "$C_Red[X] $text$C_Reset" -ErrorAction SilentlyContinue
}

function Write-Step ($text) {
    Write-Host "$C_Bold$C_Magenta* $text...$C_Reset"
}

# â”€â”€â”€ ASCII BANNER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Show-Banner {
    Clear-Host
    Write-Host "+--------------------------------------------------------+" -ForegroundColor Cyan
    Write-Host "|  ____  _____     ____  _   _   _   ____                |" -ForegroundColor Cyan
    Write-Host "| |  _ \ | ____|   / ___|| \ | | / \ |  _ \               |" -ForegroundColor Cyan
    Write-Host "| | | | |  _|  ___\___ \|  \| |/ _ \| |_) |              |" -ForegroundColor Cyan
    Write-Host "| | |_| | |___|_____|__) | |\  / ___ \  __/              |" -ForegroundColor Cyan
    Write-Host "| |____/|_____|   |____/|_| \_/_/   \_\_|                |" -ForegroundColor Cyan
    Write-Host "|                                                        |" -ForegroundColor Cyan
    Write-Host "|  Windows System Replication & Backup Utility           |" -ForegroundColor Yellow
    Write-Host "+--------------------------------------------------------+" -ForegroundColor Cyan
    Write-Host ""
}

# â”€â”€â”€ HELP DOCUMENTATION â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Show-Help {
    Show-Banner
    Write-Host "Usage:" -ForegroundColor White
    Write-Host "  .\devsnap.ps1 <command> [options]" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Commands:" -ForegroundColor White
    Write-Host "  -Backup    Scan current machine and embed all package/extension data into this file." -ForegroundColor Gray
    Write-Host "  -Restore   Read embedded package data and install everything on the target machine." -ForegroundColor Gray
    Write-Host "  -Show      Display details of the currently embedded backup data." -ForegroundColor Gray
    Write-Host "  -Clear     Remove the embedded backup data to share a fresh script." -ForegroundColor Gray
    Write-Host "  -Help      Show this help menu." -ForegroundColor Gray
    Write-Host ""
    Write-Host "Options:" -ForegroundColor White
    Write-Host "  -Force     Do not prompt for confirmation during Restore." -ForegroundColor Gray
    Write-Host ""
    Write-Host "Examples:" -ForegroundColor White
    Write-Host "  .\devsnap.ps1 -Backup" -ForegroundColor Gray
    Write-Host "  .\devsnap.ps1 -Restore -Force" -ForegroundColor Gray
    Write-Host ""
}

# â”€â”€â”€ ENVIRONMENT PATH REFRESHER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Refresh-Environment {
    Write-InfoLog "Refreshing environment path variables..."
    $sysPath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
    $usrPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$sysPath;$usrPath"
}

# â”€â”€â”€ CHECK ADMIN PRIVILEGES â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# â”€â”€â”€ GET EMBEDDED DATA â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Get-BackupData {
    if ([string]::IsNullOrWhiteSpace($BackupDataB64)) {
        return $null
    }
    try {
        $jsonBytes = [Convert]::FromBase64String($BackupDataB64)
        $jsonText = [System.Text.Encoding]::UTF8.GetString($jsonBytes)
        return ConvertFrom-Json $jsonText
    }
    catch {
        Write-ErrorMsg "Failed to decode embedded backup data. It might be corrupted."
        return $null
    }
}

# â”€â”€â”€ COMMAND: SHOW BACKUP DATA â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Cmd-Show {
    $data = Get-BackupData
    if ($null -eq $data) {
        Write-WarningMsg "No backup data currently embedded. Run with -Backup first."
        return
    }

    Show-Banner
    Write-Header "Backup Snapshot Details"
    Write-Host "Computer Name:  $($data.SystemInfo.ComputerName)" -ForegroundColor White
    Write-Host "Operating System: $($data.SystemInfo.OS)" -ForegroundColor White
    Write-Host "Backup Date:      $($data.SystemInfo.BackupDate)" -ForegroundColor White
    Write-Host ""
    Write-Host "Software & Packages Summary:" -ForegroundColor White
    Write-Host "  - WinGet Packages:         $(if ($data.Winget) { $data.Winget.Count } else { 0 })" -ForegroundColor Gray
    Write-Host "  - Chocolatey Packages:     $(if ($data.Choco) { $data.Choco.Count } else { 0 })" -ForegroundColor Gray
    Write-Host "  - Scoop Packages:          $(if ($data.Scoop) { $data.Scoop.Count } else { 0 })" -ForegroundColor Gray
    Write-Host "  - VS Code Extensions:      $(if ($data.VSCode) { $data.VSCode.Count } else { 0 })" -ForegroundColor Gray
    Write-Host "  - VS Code Insiders Exts:   $(if ($data.VSCodeInsiders) { $data.VSCodeInsiders.Count } else { 0 })" -ForegroundColor Gray
    Write-Host "  - Unmanaged Registry Apps: $(if ($data.RegistryApps) { $data.RegistryApps.Count } else { 0 })" -ForegroundColor Gray
    Write-Host ""
    
    $choice = Read-Host "Would you like to print the detailed lists? (y/N)"
    if ($choice -eq 'y' -or $choice -eq 'Y') {
        if ($data.Winget) {
            Write-Header "WinGet Packages"
            $data.Winget | Format-Table Id, Version
        }
        if ($data.Choco) {
            Write-Header "Chocolatey Packages"
            $data.Choco | Out-String | Write-Host
        }
        if ($data.Scoop) {
            Write-Header "Scoop Packages"
            $data.Scoop | Out-String | Write-Host
        }
        if ($data.VSCode) {
            Write-Header "VS Code Extensions"
            $data.VSCode | Out-String | Write-Host
        }
        if ($data.RegistryApps) {
            Write-Header "Unmanaged Registry Applications (Informational)"
            $data.RegistryApps | Format-Table Name, Publisher, Version
        }
    }
}

# â”€â”€â”€ COMMAND: CLEAR BACKUP DATA â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Cmd-Clear {
    Show-Banner
    Write-Header "Clearing Embedded Snapshot Data"
    
    $scriptPath = $PSCommandPath
    if (-not $scriptPath -or -not (Test-Path $scriptPath)) {
        $scriptPath = $MyInvocation.MyCommand.Path
    }
    if (-not $scriptPath -or -not (Test-Path $scriptPath)) {
        $scriptPath = Join-Path $PWD.Path "devsnap.ps1"
        Write-WarningMsg "Script path could not be auto-resolved. Attempting to clear data at standard location: $scriptPath"
    }
    
    if (-not (Test-Path $scriptPath)) {
        Write-ErrorMsg "Script file not found at $scriptPath. Cannot clear data."
        return
    }

    try {
        $content = [System.IO.File]::ReadAllText($scriptPath)
        
        $markerStart = "# <DEVSNAP_" + "DATA_START>"
        $markerEnd   = "# <DEVSNAP_" + "DATA_END>"
        
        $pattern = "(?s)($markerStart\r?\n).*?(\r?\n$markerEnd)"
        $replacement = "`$1`$BackupDataB64 = `"`"`$2"
        
        $newContent = $content -replace $pattern, $replacement
        
        [System.IO.File]::WriteAllText($scriptPath, $newContent, [System.Text.Encoding]::UTF8)
        
        Write-Success "Successfully cleared environment snapshot from script."
        Write-InfoLog "The script is now empty and ready to be shared!"
    }
    catch {
        Write-ErrorMsg "Failed to clear backup data: $($_.Exception.Message)"
    }
}

# â”€â”€â”€ COMMAND: BACKUP â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Cmd-Backup {
    Show-Banner
    Write-Header "Starting Windows Environment Snapshot"
    
    $systemName = $env:COMPUTERNAME
    $osName = (Get-CimInstance Win32_OperatingSystem).Caption
    $backupDate = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    
    $backupData = [PSCustomObject]@{
        SystemInfo = [PSCustomObject]@{
            ComputerName = $systemName
            OS = $osName
            BackupDate = $backupDate
        }
        Winget = @()
        Choco = @()
        Scoop = @()
        VSCode = @()
        VSCodeInsiders = @()
        RegistryApps = @()
    }

    # 1. Capture WinGet Packages
    Write-Step "Checking WinGet"
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-InfoLog "WinGet detected. Exporting package list..."
        $tempJsonPath = "$env:TEMP\devsnap-winget-export.json"
        
        try {
            # Run winget export
            Start-Process winget -ArgumentList "export -o `"$tempJsonPath`" --accept-source-agreements" -NoNewWindow -Wait
            if (Test-Path $tempJsonPath) {
                $wingetJson = Get-Content $tempJsonPath -Raw | ConvertFrom-Json
                if ($wingetJson -and $wingetJson.Sources) {
                    $wingetPkgs = @()
                    foreach ($source in $wingetJson.Sources) {
                        if ($source.Packages) {
                            foreach ($pkg in $source.Packages) {
                                $wingetPkgs += [PSCustomObject]@{
                                    Id = $pkg.PackageIdentifier
                                    Version = $pkg.Version
                                }
                            }
                        }
                    }
                    $backupData.Winget = $wingetPkgs
                    Write-Success "Captured $($wingetPkgs.Count) WinGet packages"
                }
                Remove-Item $tempJsonPath -Force -ErrorAction SilentlyContinue
            } else {
                Write-WarningMsg "WinGet export did not produce a file. Falling back to simple winget list parsing..."
                # Fallback to parsing list if export failed
                $rawList = winget list --accept-source-agreements | Out-String
                $lines = $rawList -split "`r?`n"
                # Skip header lines, find package ID and version
                $wingetPkgs = @()
                foreach ($line in $lines) {
                    if ($line -match '^\s*Name\s+Id\s+Version' -or $line -match '^-+') { continue }
                    # Match pattern of columns: Name, Id, Version, Source
                    # This is simple parsing; we parse columns by width or regex. Let's look for valid package ID strings
                    if ($line -match '\s+([A-Za-z0-9_\-]+(\.[A-Za-z0-9_\-]+)+)\s+(\S+)\s+winget') {
                        $wingetPkgs += [PSCustomObject]@{
                            Id = $Matches[1]
                            Version = $Matches[3]
                        }
                    }
                }
                $backupData.Winget = $wingetPkgs
                Write-Success "Captured $($wingetPkgs.Count) WinGet packages (fallback method)"
            }
        }
        catch {
            Write-WarningMsg "Failed to export WinGet packages: $_"
        }
    } else {
        Write-WarningMsg "WinGet not found on this system"
    }

    # 2. Capture Chocolatey Packages
    Write-Step "Checking Chocolatey"
    if (Get-Command choco -ErrorAction SilentlyContinue) {
        Write-InfoLog "Chocolatey detected. Listing local packages..."
        try {
            $chocoPkgs = choco list -lo --limit-output
            $chocoList = @()
            foreach ($line in ($chocoPkgs -split "`r?`n")) {
                $trimmed = $line.Trim()
                if ($trimmed -and $trimmed -match '\|') {
                    $parts = $trimmed.Split('|')
                    $chocoList += $parts[0]
                }
            }
            # Remove 'chocolatey' bootstrap package from list to avoid reinstalling the manager itself
            $chocoList = $chocoList | Where-Object { $_ -ne "chocolatey" -and $_ -ne "chocolatey.extension" }
            $backupData.Choco = $chocoList
            Write-Success "Captured $($chocoList.Count) Chocolatey packages"
        }
        catch {
            Write-WarningMsg "Failed to retrieve Chocolatey packages: $_"
        }
    } else {
        Write-InfoLog "Chocolatey not found"
    }

    # 3. Capture Scoop Packages
    Write-Step "Checking Scoop"
    $scoopPath = "$env:USERPROFILE\scoop\shims\scoop.ps1"
    if (Get-Command scoop -ErrorAction SilentlyContinue -or (Test-Path $scoopPath)) {
        Write-InfoLog "Scoop detected. Listing local packages..."
        try {
            $scoopCmd = if (Get-Command scoop -ErrorAction SilentlyContinue) { "scoop" } else { $scoopPath }
            $scoopPkgs = & $scoopCmd list
            $scoopList = @()
            $inAppsSection = $false
            foreach ($line in ($scoopPkgs -split "`r?`n")) {
                if ($line -match 'Installed apps') { $inAppsSection = $true; continue }
                if ($inAppsSection -and $line.Trim() -and $line.StartsWith("  ")) {
                    $parts = $line.Trim() -split '\s+'
                    if ($parts[0]) {
                        $scoopList += $parts[0]
                    }
                }
            }
            $backupData.Scoop = $scoopList
            Write-Success "Captured $($scoopList.Count) Scoop packages"
        }
        catch {
            Write-WarningMsg "Failed to retrieve Scoop packages: $_"
        }
    } else {
        Write-InfoLog "Scoop not found"
    }

    # 4. Capture VS Code Extensions
    Write-Step "Checking VS Code Extensions"
    $codePath = "$env:USERPROFILE\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd"
    $codeSystemPath = "C:\Program Files\Microsoft VS Code\bin\code.cmd"
    $codeExecutable = $null
    
    if (Get-Command code -ErrorAction SilentlyContinue) {
        $codeExecutable = "code"
    } elseif (Test-Path $codePath) {
        $codeExecutable = $codePath
    } elseif (Test-Path $codeSystemPath) {
        $codeExecutable = $codeSystemPath
    }

    if ($null -ne $codeExecutable) {
        Write-InfoLog "VS Code detected. Fetching extensions..."
        try {
            $exts = & $codeExecutable --list-extensions
            $extList = @()
            foreach ($ext in ($exts -split "`r?`n")) {
                if ($ext.Trim()) { $extList += $ext.Trim() }
            }
            $backupData.VSCode = $extList
            Write-Success "Captured $($extList.Count) VS Code extensions"
        }
        catch {
            Write-WarningMsg "Failed to fetch VS Code extensions: $_"
        }
    } else {
        Write-InfoLog "VS Code not found"
    }

    # 5. Capture VS Code Insiders Extensions
    Write-Step "Checking VS Code Insiders"
    $codeInsidersPath = "$env:USERPROFILE\AppData\Local\Programs\Microsoft VS Code Insiders\bin\code-insiders.cmd"
    $codeInsidersSystemPath = "C:\Program Files\Microsoft VS Code Insiders\bin\code-insiders.cmd"
    $codeInsidersExecutable = $null

    if (Get-Command code-insiders -ErrorAction SilentlyContinue) {
        $codeInsidersExecutable = "code-insiders"
    } elseif (Test-Path $codeInsidersPath) {
        $codeInsidersExecutable = $codeInsidersPath
    } elseif (Test-Path $codeInsidersSystemPath) {
        $codeInsidersExecutable = $codeInsidersSystemPath
    }

    if ($null -ne $codeInsidersExecutable) {
        Write-InfoLog "VS Code Insiders detected. Fetching extensions..."
        try {
            $exts = & $codeInsidersExecutable --list-extensions
            $extList = @()
            foreach ($ext in ($exts -split "`r?`n")) {
                if ($ext.Trim()) { $extList += $ext.Trim() }
            }
            $backupData.VSCodeInsiders = $extList
            Write-Success "Captured $($extList.Count) VS Code Insiders extensions"
        }
        catch {
            Write-WarningMsg "Failed to fetch VS Code Insiders extensions: $_"
        }
    }

    # 6. Capture Unmanaged Windows Applications (Registry Scan)
    Write-Step "Performing Registry scan for other software"
    try {
        $regPaths = @(
            "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
            "HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
            "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
        )
        
        $rawRegistryApps = Get-ItemProperty $regPaths -ErrorAction SilentlyContinue | Where-Object {
            $_.DisplayName -and ($_.SystemComponent -ne 1) -and (-not $_.ParentKeyName)
        }

        $registryAppsList = @()
        $seenApps = @{}
        
        # Build lookup tables of already captured apps to filter them out of registry list
        $capturedNamesAndIds = @{}
        if ($backupData.Winget) {
            foreach ($w in $backupData.Winget) {
                $capturedNamesAndIds[$w.Id.ToLower()] = $true
                $parts = $w.Id.Split('.')
                if ($parts.Count -gt 1) {
                    $capturedNamesAndIds[$parts[-1].ToLower()] = $true
                }
            }
        }
        if ($backupData.Choco) {
            foreach ($c in $backupData.Choco) {
                $capturedNamesAndIds[$c.ToLower()] = $true
            }
        }
        if ($backupData.Scoop) {
            foreach ($s in $backupData.Scoop) {
                $capturedNamesAndIds[$s.ToLower()] = $true
            }
        }

        # Noise words/common system runtimes we don't want to bother warning the user about
        $noiseRegex = "KB[0-9]{6}|Security Update|Update for|Language Pack|Redistributable|Microsoft Visual C\+\+|Driver|Intel\(R\)|NVIDIA|Realtek|ASUS|AMD"

        foreach ($app in $rawRegistryApps) {
            $name = $app.DisplayName.Trim()
            $pub = if ($app.Publisher) { $app.Publisher.Trim() } else { "Unknown" }
            $ver = if ($app.DisplayVersion) { $app.DisplayVersion.Trim() } else { "" }
            
            if ($seenApps.ContainsKey($name.ToLower())) { continue }
            if ($name -match $noiseRegex) { continue }
            
            # Check if this app was already captured by our package managers
            $isManaged = $false
            $nameLower = $name.ToLower()
            foreach ($key in $capturedNamesAndIds.Keys) {
                if ($nameLower -contains $key -or $key -contains $nameLower) {
                    $isManaged = $true
                    break
                }
            }
            if ($isManaged) { continue }

            $seenApps[$name.ToLower()] = $true
            $registryAppsList += [PSCustomObject]@{
                Name = $name
                Publisher = $pub
                Version = $ver
            }
        }
        
        $backupData.RegistryApps = $registryAppsList
        Write-Success "Captured $($registryAppsList.Count) unmanaged registry applications"
    }
    catch {
        Write-WarningMsg "Failed to perform Registry scan: $_"
    }

    # 7. Write data back into this script file!
    Write-Header "Embedding Backup Data"
    $scriptPath = $MyInvocation.MyCommand.Path
    
    if (-not $scriptPath -or -not (Test-Path $scriptPath)) {
        # Fallback if script is running in memory or through pipeline
        $scriptPath = Join-Path $PWD.Path "devsnap.ps1"
        Write-WarningMsg "Script path could not be auto-resolved. Attempting to write backup data to standard location: $scriptPath"
    }

    try {
        $jsonData = ConvertTo-Json $backupData -Depth 100
        $base64Data = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($jsonData))
        
        # Read file
        $content = Get-Content -Path $scriptPath -Raw
        
        # Split markers to prevent self-matching inside the backup function itself!
        $markerStart = "# <DEVSNAP_" + "DATA_START>"
        $markerEnd = "# <DEVSNAP_" + "DATA_END>"
        $regex = "(?s)$markerStart.*?$markerEnd"
        
        $replacement = "$markerStart`r`n`$BackupDataB64 = `"$base64Data`"`r`n$markerEnd"
        
        if ($content -match $regex) {
            $newContent = $content -replace $regex, $replacement
            # Write back using [System.IO.File]::WriteAllText with UTF-8
            [System.IO.File]::WriteAllText($scriptPath, $newContent, [System.Text.Encoding]::UTF8)
            Write-Success "Successfully embedded environment snapshot inside script: $scriptPath"
            Write-Host "You can now copy this single script file to a new PC to replicate your setup!" -ForegroundColor Yellow
        } else {
            Write-ErrorMsg "Data markers not found in the script file. Cannot self-embed. Generating separate backup file."
            $backupFilePath = Join-Path (Split-Path $scriptPath) "devsnap-backup.json"
            $jsonData | Out-File -FilePath $backupFilePath -Encoding utf8
            Write-Success "Wrote backup data to external file: $backupFilePath"
        }
    }
    catch {
        Write-ErrorMsg "Failed to write backup data: $_"
    }
    Write-Host ""
}

# â”€â”€â”€ COMMAND: RESTORE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Cmd-Restore {
    $data = Get-BackupData
    if ($null -eq $data) {
        Write-ErrorMsg "No backup data embedded in this file. Please run the script on the source computer with '-Backup' first."
        return
    }

    Show-Banner
    Write-Header "Windows Environment Restoration Wizard"
    Write-Host "This will restore the environment snapshot created on:" -ForegroundColor White
    Write-Host "  Source Computer:  $($data.SystemInfo.ComputerName)" -ForegroundColor Cyan
    Write-Host "  Operating System: $($data.SystemInfo.OS)" -ForegroundColor Cyan
    Write-Host "  Backup Date:      $($data.SystemInfo.BackupDate)" -ForegroundColor Cyan
    Write-Host ""

    # Check for Admin rights
    $isAdmin = Test-IsAdmin
    if (-not $isAdmin) {
        Write-WarningMsg "You are NOT running as Administrator."
        Write-WarningMsg "Some system applications require Administrator rights to install silently."
        Write-WarningMsg "We highly recommend running this script in an Elevated Administrator PowerShell console."
        Write-Host ""
        if (-not $Force) {
            $confirmAdmin = Read-Host "Would you like to relaunch this script as Administrator now? (Y/n)"
            if ($confirmAdmin -ne 'n' -and $confirmAdmin -ne 'N') {
                Write-InfoLog "Relaunching as Administrator..."
                Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Restore" -Verb RunAs
                exit
            }
        }
    }

    if (-not $Force) {
        $confirm = Read-Host "Are you sure you want to begin the restore process? (y/N)"
        if ($confirm -ne 'y' -and $confirm -ne 'Y') {
            Write-InfoLog "Restoration cancelled by user."
            return
        }
    }

    $successCount = 0
    $failCount = 0
    $skipCount = 0

    # 1. Restore Scoop Packages
    if ($data.Scoop -and $data.Scoop.Count -gt 0) {
        Write-Header "Restoring Scoop Packages"
        $scoopPath = "$env:USERPROFILE\scoop\shims\scoop.ps1"
        
        if (-not (Get-Command scoop -ErrorAction SilentlyContinue) -and -not (Test-Path $scoopPath)) {
            Write-Step "Installing Scoop package manager"
            try {
                Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process -Force
                Invoke-RestMethod -Uri get.scoop.sh | Invoke-Expression
                Refresh-Environment
                Write-Success "Scoop installed successfully"
            }
            catch {
                Write-ErrorMsg "Failed to install Scoop: $_"
            }
        }

        $scoopCmd = if (Get-Command scoop -ErrorAction SilentlyContinue) { "scoop" } else { $scoopPath }
        if (Test-Path $scoopPath -or (Get-Command scoop -ErrorAction SilentlyContinue)) {
            Write-InfoLog "Caching installed scoop packages..."
            $installedScoop = & $scoopCmd list
            
            foreach ($pkg in $data.Scoop) {
                if ($installedScoop -match "\b$([regex]::Escape($pkg))\b") {
                    Write-Host "[~] Scoop package '$pkg' is already installed. Skipping." -ForegroundColor Gray
                    $skipCount++
                } else {
                    Write-Step "Installing Scoop package: $pkg"
                    & $scoopCmd install $pkg
                    if ($LASTEXITCODE -eq 0) {
                        Write-Success "Successfully installed $pkg"
                        $successCount++
                    } else {
                        Write-ErrorMsg "Failed to install $pkg"
                        $failCount++
                    }
                }
            }
        } else {
            Write-ErrorMsg "Scoop is not available. Skipping scoop packages."
            $failCount += $data.Scoop.Count
        }
    }

    # 2. Restore Chocolatey Packages
    if ($data.Choco -and $data.Choco.Count -gt 0) {
        Write-Header "Restoring Chocolatey Packages"
        
        if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
            Write-Step "Installing Chocolatey package manager"
            try {
                Set-ExecutionPolicy Bypass -Scope Process -Force
                [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
                Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
                Refresh-Environment
                Write-Success "Chocolatey installed successfully"
            }
            catch {
                Write-ErrorMsg "Failed to install Chocolatey: $_"
            }
        }

        if (Get-Command choco -ErrorAction SilentlyContinue) {
            Write-InfoLog "Caching installed Chocolatey packages..."
            $installedChocoRaw = choco list -lo --limit-output
            $installedChoco = @()
            foreach ($line in ($installedChocoRaw -split "`r?`n")) {
                if ($line.Trim() -and $line.Contains('|')) {
                    $installedChoco += $line.Split('|')[0].ToLower()
                }
            }

            foreach ($pkg in $data.Choco) {
                if ($installedChoco -contains $pkg.ToLower()) {
                    Write-Host "[~] Chocolatey package '$pkg' is already installed. Skipping." -ForegroundColor Gray
                    $skipCount++
                } else {
                    Write-Step "Installing Chocolatey package: $pkg"
                    Start-Process choco -ArgumentList "install $pkg -y --no-progress" -NoNewWindow -Wait
                    # Check registry/command or choco list to verify since Start-Process wait is async
                    $verifyChoco = choco list -lo $pkg --limit-output
                    if ($verifyChoco -match "$pkg\|") {
                        Write-Success "Successfully installed $pkg"
                        $successCount++
                    } else {
                        Write-ErrorMsg "Failed to install Chocolatey package '$pkg'. Check logs above."
                        $failCount++
                    }
                }
            }
        } else {
            Write-ErrorMsg "Chocolatey is not available. Skipping Chocolatey packages."
            $failCount += $data.Choco.Count
        }
    }

    # 3. Restore WinGet Packages
    if ($data.Winget -and $data.Winget.Count -gt 0) {
        Write-Header "Restoring WinGet Packages"
        
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            Write-Step "WinGet not detected. Installing Microsoft App Installer (WinGet)"
            try {
                $url = "https://github.com/microsoft/winget-cli/releases/latest/download/Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle"
                $outPath = "$env:TEMP\Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle"
                Invoke-WebRequest -Uri $url -OutFile $outPath -UseBasicParsing
                Add-AppxPackage -Path $outPath
                Refresh-Environment
                Write-Success "WinGet Appx package installed"
            }
            catch {
                Write-ErrorMsg "Failed to download/install WinGet AppInstaller: $_"
                Write-WarningMsg "Please install 'App Installer' from the Microsoft Store to restore WinGet packages."
            }
        }

        if (Get-Command winget -ErrorAction SilentlyContinue) {
            Write-InfoLog "Caching installed WinGet packages..."
            # Query once to make it lightning fast
            $installedWinget = winget list --accept-source-agreements | Out-String
            
            foreach ($pkg in $data.Winget) {
                $escapedId = [regex]::Escape($pkg.Id)
                if ($installedWinget -match "\b$escapedId\b") {
                    Write-Host "[~] WinGet package '$($pkg.Id)' is already installed. Skipping." -ForegroundColor Gray
                    $skipCount++
                } else {
                    Write-Step "Installing WinGet package: $($pkg.Id)"
                    # Run winget install silently and accept agreements
                    $args = "install --id `"$($pkg.Id)`" --silent --accept-source-agreements --accept-package-agreements"
                    $process = Start-Process winget -ArgumentList $args -NoNewWindow -Wait -PassThru
                    if ($process.ExitCode -eq 0) {
                        Write-Success "Successfully installed $($pkg.Id)"
                        $successCount++
                    } else {
                        Write-WarningMsg "WinGet install returned code $($process.ExitCode). Verifying installation status..."
                        # Verify if it got installed anyway
                        $verifyCheck = winget list --id $pkg.Id --accept-source-agreements | Out-String
                        if ($verifyCheck -match "\b$escapedId\b") {
                            Write-Success "Verified installation of $($pkg.Id)"
                            $successCount++
                        } else {
                            Write-ErrorMsg "Failed to install WinGet package '$($pkg.Id)' (Exit Code: $($process.ExitCode))"
                            $failCount++
                        }
                    }
                }
            }
        } else {
            Write-ErrorMsg "WinGet is not available. Skipping WinGet packages."
            $failCount += $data.Winget.Count
        }
    }

    # Refresh path variable before checking for VS Code
    Refresh-Environment

    # 4. Restore VS Code Extensions
    if ($data.VSCode -and $data.VSCode.Count -gt 0) {
        Write-Header "Restoring VS Code Extensions"
        
        $codePath = "$env:USERPROFILE\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd"
        $codeSystemPath = "C:\Program Files\Microsoft VS Code\bin\code.cmd"
        $codeExecutable = $null
        
        if (Get-Command code -ErrorAction SilentlyContinue) {
            $codeExecutable = "code"
        } elseif (Test-Path $codePath) {
            $codeExecutable = $codePath
        } elseif (Test-Path $codeSystemPath) {
            $codeExecutable = $codeSystemPath
        }

        if ($null -ne $codeExecutable) {
            Write-InfoLog "Caching installed VS Code extensions..."
            $installedExts = & $codeExecutable --list-extensions
            
            foreach ($ext in $data.VSCode) {
                if ($installedExts -contains $ext.ToLower()) {
                    Write-Host "[~] VS Code extension '$ext' is already installed. Skipping." -ForegroundColor Gray
                    $skipCount++
                } else {
                    Write-Step "Installing VS Code extension: $ext"
                    & $codeExecutable --install-extension $ext --force
                    if ($LASTEXITCODE -eq 0) {
                        Write-Success "Successfully installed extension: $ext"
                        $successCount++
                    } else {
                        Write-ErrorMsg "Failed to install VS Code extension: $ext"
                        $failCount++
                    }
                }
            }
        } else {
            Write-WarningMsg "VS Code was not found on this machine. Cannot install extensions."
            $failCount += $data.VSCode.Count
        }
    }

    # 5. Restore VS Code Insiders Extensions
    if ($data.VSCodeInsiders -and $data.VSCodeInsiders.Count -gt 0) {
        Write-Header "Restoring VS Code Insiders Extensions"
        
        $codeInsidersPath = "$env:USERPROFILE\AppData\Local\Programs\Microsoft VS Code Insiders\bin\code-insiders.cmd"
        $codeInsidersSystemPath = "C:\Program Files\Microsoft VS Code Insiders\bin\code-insiders.cmd"
        $codeInsidersExecutable = $null

        if (Get-Command code-insiders -ErrorAction SilentlyContinue) {
            $codeInsidersExecutable = "code-insiders"
        } elseif (Test-Path $codeInsidersPath) {
            $codeInsidersExecutable = $codeInsidersPath
        } elseif (Test-Path $codeInsidersSystemPath) {
            $codeInsidersExecutable = $codeInsidersSystemPath
        }

        if ($null -ne $codeInsidersExecutable) {
            Write-InfoLog "Caching installed VS Code Insiders extensions..."
            $installedExts = & $codeInsidersExecutable --list-extensions
            
            foreach ($ext in $data.VSCodeInsiders) {
                if ($installedExts -contains $ext.ToLower()) {
                    Write-Host "[~] VS Code Insiders extension '$ext' is already installed. Skipping." -ForegroundColor Gray
                    $skipCount++
                } else {
                    Write-Step "Installing VS Code Insiders extension: $ext"
                    & $codeInsidersExecutable --install-extension $ext --force
                    if ($LASTEXITCODE -eq 0) {
                        Write-Success "Successfully installed extension: $ext"
                        $successCount++
                    } else {
                        Write-ErrorMsg "Failed to install VS Code Insiders extension: $ext"
                        $failCount++
                    }
                }
            }
        } else {
            Write-WarningMsg "VS Code Insiders was not found on this machine. Cannot install extensions."
            $failCount += $data.VSCodeInsiders.Count
        }
    }

    # 6. Report Unmanaged Applications
    if ($data.RegistryApps -and $data.RegistryApps.Count -gt 0) {
        Write-Header "Unmanaged Registry Applications Warning"
        Write-WarningMsg "The following applications were installed on the source machine, but are NOT managed by package managers."
        Write-WarningMsg "You will need to download and install them manually if they are required:"
        Write-Host ""
        
        foreach ($app in $data.RegistryApps) {
            Write-Host "  - $($app.Name) $(if ($app.Publisher) { "[$($app.Publisher)]" }) $(if ($app.Version) { "v$($app.Version)" })" -ForegroundColor LightYellow
        }
        Write-Host ""
    }

    # Final Summary Report
    Write-Header "Restoration Complete"
    Write-Host "Summary Report:" -ForegroundColor White
    Write-Host "  [OK] Packages/Extensions successfully installed: $successCount" -ForegroundColor Green
    Write-Host "  [~]  Packages/Extensions already installed:      $skipCount" -ForegroundColor Gray
    Write-Host "  [X]  Installations failed or skipped due to env: $failCount" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please restart your computer or close/reopen your terminal to ensure all environmental changes take effect." -ForegroundColor Yellow
    Write-Host ""
}

# â”€â”€â”€ INTERACTIVE MENU â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
function Show-Menu {
    while ($true) {
        Show-Banner
        $data = Get-BackupData
        if ($null -ne $data) {
            Write-Host "Embedded Backup Info:" -ForegroundColor Gray
            Write-Host "  Computer: $($data.SystemInfo.ComputerName) | OS: $($data.SystemInfo.OS) | Date: $($data.SystemInfo.BackupDate)" -ForegroundColor Gray
            Write-Host ""
        } else {
            Write-Host "Status: No backup snapshot currently embedded." -ForegroundColor DarkGray
            Write-Host ""
        }

        Write-Host "Please select an option:" -ForegroundColor White
        Write-Host "  1) Backup Current PC (Scan and embed apps & VS Code extensions)" -ForegroundColor Cyan
        Write-Host "  2) Restore Target PC (Install all saved apps & extensions)" -ForegroundColor Cyan
        Write-Host "  3) Show Details of Saved Backup" -ForegroundColor Cyan
        Write-Host "  4) Clear Saved Backup Data" -ForegroundColor Cyan
        Write-Host "  5) Help & Usage Info" -ForegroundColor Cyan
        Write-Host "  6) Exit" -ForegroundColor Cyan
        Write-Host ""
        
        $choice = Read-Host "Enter choice (1-6)"
        
        switch ($choice) {
            "1" { Cmd-Backup; Read-Host "Press Enter to return to menu..."; break }
            "2" { Cmd-Restore; Read-Host "Press Enter to return to menu..."; break }
            "3" { Cmd-Show; Read-Host "Press Enter to return to menu..."; break }
            "4" { Cmd-Clear; Read-Host "Press Enter to return to menu..."; break }
            "5" { Show-Help; Read-Host "Press Enter to return to menu..."; break }
            "6" { exit }
            default { Write-ErrorMsg "Invalid choice. Please choose between 1 and 6." ; Start-Sleep -Seconds 1 }
        }
    }
}

# â”€â”€â”€ ENTRYPOINT EXECUTION â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
if ($Help) {
    Show-Help
} elseif ($Backup) {
    Cmd-Backup
} elseif ($Restore) {
    Cmd-Restore
} elseif ($Show) {
    Cmd-Show
} elseif ($Clear) {
    Cmd-Clear
} else {
    # If no parameters, run the interactive guided menu
    Show-Menu
}
