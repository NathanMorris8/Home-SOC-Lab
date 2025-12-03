<#
.SYNOPSIS
    Downloads and installs Sysmon with a security-focused configuration.

.DESCRIPTION
    This script automates the installation of Sysmon (System Monitor) with
    a configuration optimized for security monitoring. Sysmon provides 
    detailed logging of process creation, network connections, file changes,
    and more.

.PARAMETER ConfigUrl
    URL to download Sysmon configuration from.
    Default: SwiftOnSecurity's community config

.PARAMETER ConfigPath
    Local path to a Sysmon configuration file.
    If provided, this overrides ConfigUrl.

.PARAMETER InstallPath
    Directory to install Sysmon.
    Default: C:\Tools\Sysmon

.EXAMPLE
    .\install-sysmon.ps1
    
.EXAMPLE
    .\install-sysmon.ps1 -ConfigPath "C:\Configs\custom-sysmon.xml"

.NOTES
    Author: Home SOC Lab
    Version: 1.0
    Requires: Administrator privileges
    
    Key Sysmon Event IDs:
    - 1: Process creation
    - 3: Network connection
    - 7: Image loaded
    - 8: CreateRemoteThread
    - 10: Process access
    - 11: File creation
    - 12-14: Registry events
    - 22: DNS query
#>

[CmdletBinding()]
param(
    [Parameter()]
    [string]$ConfigUrl = "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml",
    
    [Parameter()]
    [string]$ConfigPath = "",
    
    [Parameter()]
    [string]$InstallPath = "C:\Tools\Sysmon"
)

#Requires -RunAsAdministrator

# ============================================
# CONFIGURATION
# ============================================

$SysmonDownloadUrl = "https://download.sysinternals.com/files/Sysmon.zip"
$ErrorActionPreference = "Stop"

# ============================================
# FUNCTIONS
# ============================================

function Write-Status {
    param(
        [string]$Message,
        [string]$Status = "INFO"
    )
    
    $colors = @{
        "INFO" = "Yellow"
        "SUCCESS" = "Green"
        "ERROR" = "Red"
        "WARNING" = "DarkYellow"
    }
    
    $prefix = switch ($Status) {
        "INFO" { "[*]" }
        "SUCCESS" { "[+]" }
        "ERROR" { "[!]" }
        "WARNING" { "[!]" }
    }
    
    Write-Host "$prefix $Message" -ForegroundColor $colors[$Status]
}

function Test-SysmonInstalled {
    $service = Get-Service -Name "Sysmon*" -ErrorAction SilentlyContinue
    return $null -ne $service
}

# ============================================
# MAIN SCRIPT
# ============================================

Write-Host "`n" -NoNewline
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Sysmon Installation Script           " -ForegroundColor Cyan
Write-Host "  Home SOC Lab                         " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "`n"

# Check for admin privileges
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Status "This script requires Administrator privileges" -Status "ERROR"
    exit 1
}

Write-Status "Running with Administrator privileges" -Status "SUCCESS"

# ============================================
# 1. CHECK IF SYSMON IS ALREADY INSTALLED
# ============================================

Write-Host "`n--- Checking Existing Installation ---" -ForegroundColor Cyan

if (Test-SysmonInstalled) {
    $sysmonService = Get-Service -Name "Sysmon*"
    Write-Status "Sysmon is already installed: $($sysmonService.Name)" -Status "WARNING"
    
    $response = Read-Host "Do you want to update the configuration? (y/n)"
    if ($response -ne 'y') {
        Write-Status "Exiting without changes" -Status "INFO"
        exit 0
    }
    
    $updateOnly = $true
}
else {
    Write-Status "Sysmon is not currently installed" -Status "INFO"
    $updateOnly = $false
}

# ============================================
# 2. CREATE INSTALLATION DIRECTORY
# ============================================

Write-Host "`n--- Preparing Installation Directory ---" -ForegroundColor Cyan

if (-not (Test-Path $InstallPath)) {
    try {
        New-Item -Path $InstallPath -ItemType Directory -Force | Out-Null
        Write-Status "Created directory: $InstallPath" -Status "SUCCESS"
    }
    catch {
        Write-Status "Failed to create directory: $_" -Status "ERROR"
        exit 1
    }
}
else {
    Write-Status "Using existing directory: $InstallPath" -Status "INFO"
}

# ============================================
# 3. DOWNLOAD SYSMON
# ============================================

if (-not $updateOnly) {
    Write-Host "`n--- Downloading Sysmon ---" -ForegroundColor Cyan
    
    $sysmonZip = Join-Path $InstallPath "Sysmon.zip"
    
    try {
        Write-Status "Downloading from: $SysmonDownloadUrl" -Status "INFO"
        
        # Use TLS 1.2
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        
        Invoke-WebRequest -Uri $SysmonDownloadUrl -OutFile $sysmonZip -UseBasicParsing
        Write-Status "Download complete" -Status "SUCCESS"
    }
    catch {
        Write-Status "Failed to download Sysmon: $_" -Status "ERROR"
        exit 1
    }
    
    # Extract Sysmon
    Write-Host "`n--- Extracting Sysmon ---" -ForegroundColor Cyan
    
    try {
        Expand-Archive -Path $sysmonZip -DestinationPath $InstallPath -Force
        Write-Status "Extraction complete" -Status "SUCCESS"
        
        # Cleanup zip
        Remove-Item $sysmonZip -Force
    }
    catch {
        Write-Status "Failed to extract Sysmon: $_" -Status "ERROR"
        exit 1
    }
}

# ============================================
# 4. DOWNLOAD/PREPARE CONFIGURATION
# ============================================

Write-Host "`n--- Preparing Sysmon Configuration ---" -ForegroundColor Cyan

$configFile = Join-Path $InstallPath "sysmonconfig.xml"

if ($ConfigPath -and (Test-Path $ConfigPath)) {
    # Use provided local config
    Write-Status "Using local configuration: $ConfigPath" -Status "INFO"
    Copy-Item -Path $ConfigPath -Destination $configFile -Force
}
else {
    # Download config from URL
    Write-Status "Downloading configuration from: $ConfigUrl" -Status "INFO"
    
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $ConfigUrl -OutFile $configFile -UseBasicParsing
        Write-Status "Configuration downloaded" -Status "SUCCESS"
    }
    catch {
        Write-Status "Failed to download configuration: $_" -Status "ERROR"
        exit 1
    }
}

# ============================================
# 5. INSTALL/UPDATE SYSMON
# ============================================

Write-Host "`n--- Installing Sysmon ---" -ForegroundColor Cyan

# Determine architecture
$arch = if ([Environment]::Is64BitOperatingSystem) { "64" } else { "" }
$sysmonExe = Join-Path $InstallPath "Sysmon$arch.exe"

if (-not (Test-Path $sysmonExe)) {
    Write-Status "Sysmon executable not found: $sysmonExe" -Status "ERROR"
    exit 1
}

try {
    if ($updateOnly) {
        # Update configuration only
        Write-Status "Updating Sysmon configuration..." -Status "INFO"
        $process = Start-Process -FilePath $sysmonExe -ArgumentList "-c", $configFile -Wait -PassThru -NoNewWindow
    }
    else {
        # Full installation
        Write-Status "Installing Sysmon with configuration..." -Status "INFO"
        $process = Start-Process -FilePath $sysmonExe -ArgumentList "-accepteula", "-i", $configFile -Wait -PassThru -NoNewWindow
    }
    
    if ($process.ExitCode -eq 0) {
        Write-Status "Sysmon installation/update successful" -Status "SUCCESS"
    }
    else {
        Write-Status "Sysmon returned exit code: $($process.ExitCode)" -Status "WARNING"
    }
}
catch {
    Write-Status "Failed to install Sysmon: $_" -Status "ERROR"
    exit 1
}

# ============================================
# 6. VERIFY INSTALLATION
# ============================================

Write-Host "`n--- Verifying Installation ---" -ForegroundColor Cyan

# Check service
$sysmonService = Get-Service -Name "Sysmon*" -ErrorAction SilentlyContinue

if ($sysmonService) {
    Write-Status "Sysmon service: $($sysmonService.Name) - $($sysmonService.Status)" -Status "SUCCESS"
}
else {
    Write-Status "Sysmon service not found" -Status "ERROR"
}

# Check event log
$eventLog = Get-WinEvent -ListLog "Microsoft-Windows-Sysmon/Operational" -ErrorAction SilentlyContinue

if ($eventLog) {
    Write-Status "Sysmon event log: Enabled (Max Size: $([math]::Round($eventLog.MaximumSizeInBytes / 1MB, 2)) MB)" -Status "SUCCESS"
}
else {
    Write-Status "Sysmon event log not found" -Status "WARNING"
}

# Get recent events
$recentEvents = Get-WinEvent -LogName "Microsoft-Windows-Sysmon/Operational" -MaxEvents 5 -ErrorAction SilentlyContinue

if ($recentEvents) {
    Write-Status "Sysmon is generating events" -Status "SUCCESS"
    Write-Host "`n  Recent Event IDs:" -ForegroundColor Yellow
    $recentEvents | ForEach-Object {
        Write-Host "    - Event ID $($_.Id): $($_.TimeCreated)" -ForegroundColor White
    }
}

# ============================================
# SUMMARY
# ============================================

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  Installation Complete                " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

Write-Host @"

Sysmon has been installed with the following configuration:

  Installation Path: $InstallPath
  Configuration:     $configFile
  Service Name:      $($sysmonService.Name)
  Service Status:    $($sysmonService.Status)

Key Event IDs to monitor:
  1  - Process creation (with command line)
  3  - Network connection
  7  - Image loaded (DLL loading)
  8  - CreateRemoteThread (injection)
  10 - Process access
  11 - File creation
  12 - Registry key create/delete
  13 - Registry value set
  22 - DNS query

Wazuh collection - add to ossec.conf:
  <localfile>
    <location>Microsoft-Windows-Sysmon/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>

Useful commands:
  View config:    $sysmonExe -s
  Update config:  $sysmonExe -c <config.xml>
  Uninstall:      $sysmonExe -u

"@ -ForegroundColor White

Write-Status "Installation complete!" -Status "SUCCESS"

