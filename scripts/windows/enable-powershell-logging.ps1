<#
.SYNOPSIS
    Enables comprehensive PowerShell logging for security monitoring.

.DESCRIPTION
    This script configures Windows to log PowerShell activity including:
    - Module Logging (Event ID 4103)
    - Script Block Logging (Event ID 4104)
    - Transcription (text files of all PS sessions)
    
    These logs are essential for detecting malicious PowerShell usage
    and are collected by Wazuh for security analysis.

.PARAMETER TranscriptPath
    Path to store PowerShell transcription logs.
    Default: C:\PSTranscripts

.EXAMPLE
    .\enable-powershell-logging.ps1
    
.EXAMPLE
    .\enable-powershell-logging.ps1 -TranscriptPath "D:\Logs\PSTranscripts"

.NOTES
    Author: Home SOC Lab
    Version: 1.0
    Requires: Administrator privileges
    
    MITRE ATT&CK Relevance:
    - T1059.001 - PowerShell
    - T1027 - Obfuscated Files or Information
#>

[CmdletBinding()]
param(
    [Parameter()]
    [string]$TranscriptPath = "C:\PSTranscripts"
)

#Requires -RunAsAdministrator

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

function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [object]$Value,
        [string]$Type = "DWord"
    )
    
    try {
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
            Write-Status "Created registry path: $Path" -Status "SUCCESS"
        }
        
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force
        Write-Status "Set $Name = $Value" -Status "SUCCESS"
        return $true
    }
    catch {
        Write-Status "Failed to set $Name : $_" -Status "ERROR"
        return $false
    }
}

# ============================================
# MAIN SCRIPT
# ============================================

Write-Host "`n" -NoNewline
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  PowerShell Logging Configuration     " -ForegroundColor Cyan
Write-Host "  Home SOC Lab                         " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "`n"

# Check for admin privileges
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Status "This script requires Administrator privileges" -Status "ERROR"
    Write-Status "Please run PowerShell as Administrator and try again" -Status "ERROR"
    exit 1
}

Write-Status "Running with Administrator privileges" -Status "SUCCESS"

# ============================================
# 1. ENABLE MODULE LOGGING
# ============================================

Write-Host "`n--- Configuring Module Logging ---" -ForegroundColor Cyan

$moduleLoggingPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging"
$moduleNamesPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging\ModuleNames"

Set-RegistryValue -Path $moduleLoggingPath -Name "EnableModuleLogging" -Value 1

if (-not (Test-Path $moduleNamesPath)) {
    New-Item -Path $moduleNamesPath -Force | Out-Null
}
Set-RegistryValue -Path $moduleNamesPath -Name "*" -Value "*" -Type "String"

Write-Status "Module Logging enabled - will log all module activity" -Status "INFO"

# ============================================
# 2. ENABLE SCRIPT BLOCK LOGGING
# ============================================

Write-Host "`n--- Configuring Script Block Logging ---" -ForegroundColor Cyan

$scriptBlockPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging"

Set-RegistryValue -Path $scriptBlockPath -Name "EnableScriptBlockLogging" -Value 1
Set-RegistryValue -Path $scriptBlockPath -Name "EnableScriptBlockInvocationLogging" -Value 1

Write-Status "Script Block Logging enabled - will log script content" -Status "INFO"

# ============================================
# 3. ENABLE TRANSCRIPTION
# ============================================

Write-Host "`n--- Configuring Transcription ---" -ForegroundColor Cyan

$transcriptionPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\Transcription"

# Create transcript directory
if (-not (Test-Path $TranscriptPath)) {
    try {
        New-Item -Path $TranscriptPath -ItemType Directory -Force | Out-Null
        Write-Status "Created transcript directory: $TranscriptPath" -Status "SUCCESS"
    }
    catch {
        Write-Status "Failed to create transcript directory: $_" -Status "ERROR"
    }
}

Set-RegistryValue -Path $transcriptionPath -Name "EnableTranscripting" -Value 1
Set-RegistryValue -Path $transcriptionPath -Name "OutputDirectory" -Value $TranscriptPath -Type "String"
Set-RegistryValue -Path $transcriptionPath -Name "EnableInvocationHeader" -Value 1

Write-Status "Transcription enabled - logs stored in: $TranscriptPath" -Status "INFO"

# ============================================
# 4. CONFIGURE WINDOWS EVENT LOG SIZE
# ============================================

Write-Host "`n--- Configuring Event Log Sizes ---" -ForegroundColor Cyan

try {
    # Increase PowerShell Operational log size to 100MB
    $logName = "Microsoft-Windows-PowerShell/Operational"
    $log = Get-WinEvent -ListLog $logName -ErrorAction SilentlyContinue
    if ($log) {
        $newSize = 100MB
        Limit-EventLog -LogName $logName -MaximumSize $newSize -ErrorAction SilentlyContinue
        wevtutil sl $logName /ms:104857600
        Write-Status "Set PowerShell Operational log size to 100MB" -Status "SUCCESS"
    }
}
catch {
    Write-Status "Could not modify log size (may require reboot): $_" -Status "WARNING"
}

# ============================================
# 5. VERIFICATION
# ============================================

Write-Host "`n--- Verification ---" -ForegroundColor Cyan

Write-Host "`nRegistry Settings:" -ForegroundColor Yellow

$settings = @(
    @{Path = $moduleLoggingPath; Name = "EnableModuleLogging"},
    @{Path = $scriptBlockPath; Name = "EnableScriptBlockLogging"},
    @{Path = $scriptBlockPath; Name = "EnableScriptBlockInvocationLogging"},
    @{Path = $transcriptionPath; Name = "EnableTranscripting"},
    @{Path = $transcriptionPath; Name = "OutputDirectory"}
)

foreach ($setting in $settings) {
    try {
        $value = Get-ItemProperty -Path $setting.Path -Name $setting.Name -ErrorAction Stop
        Write-Host "  $($setting.Name): $($value.$($setting.Name))" -ForegroundColor Green
    }
    catch {
        Write-Host "  $($setting.Name): NOT SET" -ForegroundColor Red
    }
}

# ============================================
# 6. TEST LOGGING
# ============================================

Write-Host "`n--- Testing Logging ---" -ForegroundColor Cyan

# Generate a test log entry
$testCommand = "Write-Host 'PowerShell Logging Test - $(Get-Date)'"
Invoke-Expression $testCommand

Start-Sleep -Seconds 2

# Check for recent PowerShell events
$recentEvents = Get-WinEvent -LogName "Microsoft-Windows-PowerShell/Operational" -MaxEvents 5 -ErrorAction SilentlyContinue

if ($recentEvents) {
    Write-Status "PowerShell events are being logged successfully" -Status "SUCCESS"
}
else {
    Write-Status "Could not verify logging - may need restart" -Status "WARNING"
}

# ============================================
# SUMMARY
# ============================================

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  Configuration Complete               " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

Write-Host @"

PowerShell logging has been configured with:

  Module Logging:       ENABLED (Event ID 4103)
  Script Block Logging: ENABLED (Event ID 4104)
  Transcription:        ENABLED ($TranscriptPath)

Event locations:
  - Event Viewer > Applications and Services Logs > 
    Microsoft > Windows > PowerShell > Operational

Wazuh collection:
  - Add to ossec.conf:
    <localfile>
      <location>Microsoft-Windows-PowerShell/Operational</location>
      <log_format>eventchannel</log_format>
    </localfile>

IMPORTANT: A system restart may be required for all changes 
to take effect.

"@ -ForegroundColor White

Write-Status "Configuration complete!" -Status "SUCCESS"

