# 🪟 Windows Agent Setup Guide

This guide covers installing the Wazuh agent on Windows, configuring Sysmon for advanced monitoring, and enabling PowerShell logging for comprehensive endpoint visibility.

---

## 📋 Table of Contents

- [Prerequisites](#prerequisites)
- [Part 1: Install Wazuh Agent](#part-1-install-wazuh-agent)
- [Part 2: Install and Configure Sysmon](#part-2-install-and-configure-sysmon)
- [Part 3: Enable PowerShell Logging](#part-3-enable-powershell-logging)
- [Part 4: Configure Wazuh Agent for Sysmon](#part-4-configure-wazuh-agent-for-sysmon)
- [Verify Log Collection](#verify-log-collection)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before starting, ensure you have:

- [ ] Windows 10/11 Pro or Enterprise (or Windows Server)
- [ ] Administrator access
- [ ] Wazuh server IP address and agent enrollment key
- [ ] Network connectivity to Wazuh server (port 1514/1515)
- [ ] PowerShell 5.1 or later

### Get Wazuh Server Info

From your Wazuh server, get the agent enrollment password:

```bash
# On Wazuh server
sudo cat /var/ossec/etc/authd.pass
```

Note your Wazuh server IP: `192.168.1.100` (example)

---

## Part 1: Install Wazuh Agent

### Method 1: GUI Installation (Recommended for Beginners)

#### Step 1: Download the Agent

1. Open browser and go to: https://packages.wazuh.com/4.x/windows/wazuh-agent-4.7.0-1.msi
2. Or visit: https://documentation.wazuh.com/current/installation-guide/wazuh-agent/wazuh-agent-package-windows.html

#### Step 2: Run the Installer

1. Right-click the downloaded `.msi` file → **Run as Administrator**
2. Click **Next** on the welcome screen
3. Accept the license agreement
4. Enter your Wazuh server details:
   - **Manager IP:** `192.168.1.100`
   - **Agent name:** `YOURPC-Windows` (use a descriptive name)
5. Click **Install**
6. Click **Finish**

#### Step 3: Start the Agent

```powershell
# Open PowerShell as Administrator
# Start the agent service
Start-Service WazuhSvc

# Verify it's running
Get-Service WazuhSvc
```

### Method 2: Command Line Installation

```powershell
# Open PowerShell as Administrator

# Download the agent
Invoke-WebRequest -Uri "https://packages.wazuh.com/4.x/windows/wazuh-agent-4.7.0-1.msi" -OutFile "$env:TEMP\wazuh-agent.msi"

# Install with parameters
msiexec.exe /i "$env:TEMP\wazuh-agent.msi" /q `
    WAZUH_MANAGER="192.168.1.100" `
    WAZUH_AGENT_NAME="YOURPC-Windows" `
    WAZUH_REGISTRATION_SERVER="192.168.1.100"

# Start the service
Start-Service WazuhSvc
```

### Method 3: Using Deployment Script

Save this as `install-wazuh-agent.ps1`:

```powershell
<#
.SYNOPSIS
    Automated Wazuh Agent installation script
.DESCRIPTION
    Downloads and installs Wazuh agent with specified configuration
.PARAMETER ManagerIP
    IP address of the Wazuh manager
.PARAMETER AgentName
    Name to register the agent as
.EXAMPLE
    .\install-wazuh-agent.ps1 -ManagerIP "192.168.1.100" -AgentName "WORKSTATION01"
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$ManagerIP,
    
    [Parameter(Mandatory=$false)]
    [string]$AgentName = $env:COMPUTERNAME
)

# Check for admin privileges
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Error "This script requires Administrator privileges. Please run as Administrator."
    exit 1
}

$WazuhVersion = "4.7.0-1"
$DownloadUrl = "https://packages.wazuh.com/4.x/windows/wazuh-agent-$WazuhVersion.msi"
$InstallerPath = "$env:TEMP\wazuh-agent-$WazuhVersion.msi"

Write-Host "[*] Downloading Wazuh Agent $WazuhVersion..." -ForegroundColor Yellow
try {
    Invoke-WebRequest -Uri $DownloadUrl -OutFile $InstallerPath -ErrorAction Stop
    Write-Host "[+] Download complete" -ForegroundColor Green
} catch {
    Write-Error "Failed to download agent: $_"
    exit 1
}

Write-Host "[*] Installing Wazuh Agent..." -ForegroundColor Yellow
$InstallArgs = @(
    "/i", $InstallerPath,
    "/q",
    "WAZUH_MANAGER=$ManagerIP",
    "WAZUH_AGENT_NAME=$AgentName",
    "WAZUH_REGISTRATION_SERVER=$ManagerIP"
)

Start-Process "msiexec.exe" -ArgumentList $InstallArgs -Wait -NoNewWindow

Write-Host "[*] Starting Wazuh service..." -ForegroundColor Yellow
Start-Service WazuhSvc

$Service = Get-Service WazuhSvc
if ($Service.Status -eq "Running") {
    Write-Host "[+] Wazuh Agent installed and running successfully!" -ForegroundColor Green
    Write-Host "[+] Agent Name: $AgentName" -ForegroundColor Green
    Write-Host "[+] Manager: $ManagerIP" -ForegroundColor Green
} else {
    Write-Error "Service is not running. Check logs at C:\Program Files (x86)\ossec-agent\logs\"
}

# Cleanup
Remove-Item $InstallerPath -Force -ErrorAction SilentlyContinue
```

Run it:
```powershell
.\install-wazuh-agent.ps1 -ManagerIP "192.168.1.100" -AgentName "MyWindows10"
```

---

## Part 2: Install and Configure Sysmon

Sysmon (System Monitor) provides detailed logging of process creation, network connections, file changes, and more.

### Step 1: Download Sysmon

```powershell
# Create tools directory
New-Item -Path "C:\Tools" -ItemType Directory -Force
cd C:\Tools

# Download Sysmon
Invoke-WebRequest -Uri "https://download.sysinternals.com/files/Sysmon.zip" -OutFile "Sysmon.zip"

# Extract
Expand-Archive -Path "Sysmon.zip" -DestinationPath ".\Sysmon" -Force
```

### Step 2: Download Sysmon Configuration

We'll use the SwiftOnSecurity Sysmon config (community standard) or our custom config:

```powershell
# Download SwiftOnSecurity config
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml" -OutFile "C:\Tools\Sysmon\sysmonconfig.xml"
```

Or use our **custom security-focused config** (copy from `scripts/windows/sysmon-config.xml`):

```powershell
# Copy from this repository
Copy-Item ".\scripts\windows\sysmon-config.xml" -Destination "C:\Tools\Sysmon\sysmonconfig.xml"
```

### Step 3: Install Sysmon

```powershell
# Navigate to Sysmon directory
cd C:\Tools\Sysmon

# Install Sysmon with config (accept EULA with -accepteula)
.\Sysmon64.exe -accepteula -i sysmonconfig.xml

# Verify installation
Get-Service Sysmon64
```

Expected output:
```
Status   Name               DisplayName
------   ----               -----------
Running  Sysmon64           Sysmon64
```

### Step 4: Verify Sysmon Logging

```powershell
# Check Sysmon event log
Get-WinEvent -LogName "Microsoft-Windows-Sysmon/Operational" -MaxEvents 5 | Format-List
```

### Update Sysmon Config (When Needed)

```powershell
# Update configuration
C:\Tools\Sysmon\Sysmon64.exe -c C:\Tools\Sysmon\sysmonconfig.xml

# View current configuration
C:\Tools\Sysmon\Sysmon64.exe -s
```

### Uninstall Sysmon (If Needed)

```powershell
C:\Tools\Sysmon\Sysmon64.exe -u
```

---

## Part 3: Enable PowerShell Logging

Enable comprehensive PowerShell logging to capture script execution, module loading, and command history.

### Method 1: Group Policy (Recommended)

1. Press `Win + R`, type `gpedit.msc`, press Enter
2. Navigate to: **Computer Configuration > Administrative Templates > Windows Components > Windows PowerShell**

Enable these settings:

| Setting | Value |
|---------|-------|
| Turn on Module Logging | **Enabled**, Module Names: `*` |
| Turn on PowerShell Script Block Logging | **Enabled** |
| Turn on PowerShell Transcription | **Enabled**, Directory: `C:\PSTranscripts` |

3. Create transcription directory:
```powershell
New-Item -Path "C:\PSTranscripts" -ItemType Directory -Force
```

4. Apply group policy:
```powershell
gpupdate /force
```

### Method 2: Registry (Script-Based)

Run this PowerShell script as Administrator:

```powershell
<#
.SYNOPSIS
    Enable PowerShell logging via registry
.DESCRIPTION
    Enables Module Logging, Script Block Logging, and Transcription
#>

# Enable Module Logging
$ModuleLoggingPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging"
$ModuleLoggingNames = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging\ModuleNames"

if (-not (Test-Path $ModuleLoggingPath)) {
    New-Item -Path $ModuleLoggingPath -Force | Out-Null
}
Set-ItemProperty -Path $ModuleLoggingPath -Name "EnableModuleLogging" -Value 1

if (-not (Test-Path $ModuleLoggingNames)) {
    New-Item -Path $ModuleLoggingNames -Force | Out-Null
}
Set-ItemProperty -Path $ModuleLoggingNames -Name "*" -Value "*"

Write-Host "[+] Module Logging enabled" -ForegroundColor Green

# Enable Script Block Logging
$ScriptBlockPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging"

if (-not (Test-Path $ScriptBlockPath)) {
    New-Item -Path $ScriptBlockPath -Force | Out-Null
}
Set-ItemProperty -Path $ScriptBlockPath -Name "EnableScriptBlockLogging" -Value 1
Set-ItemProperty -Path $ScriptBlockPath -Name "EnableScriptBlockInvocationLogging" -Value 1

Write-Host "[+] Script Block Logging enabled" -ForegroundColor Green

# Enable Transcription
$TranscriptionPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\Transcription"
$TranscriptDir = "C:\PSTranscripts"

if (-not (Test-Path $TranscriptionPath)) {
    New-Item -Path $TranscriptionPath -Force | Out-Null
}
Set-ItemProperty -Path $TranscriptionPath -Name "EnableTranscripting" -Value 1
Set-ItemProperty -Path $TranscriptionPath -Name "OutputDirectory" -Value $TranscriptDir
Set-ItemProperty -Path $TranscriptionPath -Name "EnableInvocationHeader" -Value 1

# Create transcription directory
if (-not (Test-Path $TranscriptDir)) {
    New-Item -Path $TranscriptDir -ItemType Directory -Force | Out-Null
}

Write-Host "[+] Transcription enabled (Directory: $TranscriptDir)" -ForegroundColor Green
Write-Host "[*] PowerShell logging configuration complete!" -ForegroundColor Yellow
```

### Verify PowerShell Logging

```powershell
# Run a test command
Write-Host "Test logging" -ForegroundColor Cyan

# Check for script block logs
Get-WinEvent -LogName "Microsoft-Windows-PowerShell/Operational" -MaxEvents 5 | 
    Where-Object { $_.Id -eq 4104 } | 
    Format-List TimeCreated, Message

# Check transcription files
Get-ChildItem C:\PSTranscripts -Recurse
```

---

## Part 4: Configure Wazuh Agent for Sysmon

Configure the Wazuh agent to collect Sysmon and PowerShell logs.

### Edit Agent Configuration

1. Open the Wazuh agent configuration file:
   - Location: `C:\Program Files (x86)\ossec-agent\ossec.conf`
   - Open with Administrator privileges

2. Add the following within the `<ossec_config>` section:

```xml
<!-- Sysmon Event Collection -->
<localfile>
  <location>Microsoft-Windows-Sysmon/Operational</location>
  <log_format>eventchannel</log_format>
</localfile>

<!-- PowerShell Operational Logs -->
<localfile>
  <location>Microsoft-Windows-PowerShell/Operational</location>
  <log_format>eventchannel</log_format>
</localfile>

<!-- PowerShell Script Block Logs -->
<localfile>
  <location>Windows PowerShell</location>
  <log_format>eventchannel</log_format>
</localfile>

<!-- Windows Security Events -->
<localfile>
  <location>Security</location>
  <log_format>eventchannel</log_format>
</localfile>

<!-- Windows System Events -->
<localfile>
  <location>System</location>
  <log_format>eventchannel</log_format>
</localfile>

<!-- Windows Defender Logs -->
<localfile>
  <location>Microsoft-Windows-Windows Defender/Operational</location>
  <log_format>eventchannel</log_format>
</localfile>
```

### Complete ossec.conf Example

```xml
<ossec_config>
  <client>
    <server>
      <address>192.168.1.100</address>
      <port>1514</port>
      <protocol>tcp</protocol>
    </server>
    <enrollment>
      <enabled>yes</enabled>
      <manager_address>192.168.1.100</manager_address>
      <port>1515</port>
    </enrollment>
  </client>

  <client_buffer>
    <disabled>no</disabled>
    <queue_size>5000</queue_size>
    <events_per_second>500</events_per_second>
  </client_buffer>

  <!-- Log Collection -->
  <localfile>
    <location>Microsoft-Windows-Sysmon/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>

  <localfile>
    <location>Microsoft-Windows-PowerShell/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>
  
  <localfile>
    <location>Windows PowerShell</location>
    <log_format>eventchannel</log_format>
  </localfile>

  <localfile>
    <location>Security</location>
    <log_format>eventchannel</log_format>
  </localfile>

  <localfile>
    <location>System</location>
    <log_format>eventchannel</log_format>
  </localfile>

  <localfile>
    <location>Microsoft-Windows-Windows Defender/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>

  <!-- File Integrity Monitoring -->
  <syscheck>
    <disabled>no</disabled>
    <frequency>300</frequency>
    <directories check_all="yes" realtime="yes">C:\Windows\System32\drivers\etc</directories>
    <directories check_all="yes" realtime="yes">C:\Users\*\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup</directories>
    <ignore>C:\Windows\System32\LogFiles</ignore>
  </syscheck>

  <!-- Rootcheck -->
  <rootcheck>
    <disabled>no</disabled>
    <windows_audit>yes</windows_audit>
    <windows_malware>yes</windows_malware>
    <windows_apps>yes</windows_apps>
  </rootcheck>
</ossec_config>
```

### Restart Agent

```powershell
# Restart to apply changes
Restart-Service WazuhSvc

# Verify it's running
Get-Service WazuhSvc
```

---

## Verify Log Collection

### Check Agent Connection (On Wazuh Server)

```bash
# SSH to Wazuh server
# List connected agents
sudo /var/ossec/bin/agent_control -l

# Check specific agent
sudo /var/ossec/bin/agent_control -i <agent_id>
```

### Check Logs in Dashboard

1. Open Wazuh Dashboard: `https://192.168.1.100`
2. Go to **Modules > Security Events**
3. Filter by agent name
4. Look for:
   - `Sysmon` events (Event ID 1, 3, 7, etc.)
   - `PowerShell` events (Event ID 4103, 4104)
   - `Security` events (Event ID 4624, 4625, etc.)

### Generate Test Events

```powershell
# Generate Sysmon process event
notepad.exe

# Generate PowerShell logging event
$test = "This is a test command for logging verification"
Write-Host $test

# Generate network connection (Sysmon Event 3)
Test-NetConnection google.com -Port 443

# Generate file creation
New-Item -Path "C:\Temp\test.txt" -ItemType File -Force
```

---

## Troubleshooting

### Agent Not Connecting

```powershell
# Check agent status
& "C:\Program Files (x86)\ossec-agent\agent-control.exe" -s

# Check agent log
Get-Content "C:\Program Files (x86)\ossec-agent\ossec.log" -Tail 50

# Verify network connectivity
Test-NetConnection -ComputerName 192.168.1.100 -Port 1514
Test-NetConnection -ComputerName 192.168.1.100 -Port 1515
```

### Sysmon Not Logging

```powershell
# Check service
Get-Service Sysmon64

# Verify event log exists
Get-WinEvent -ListLog "Microsoft-Windows-Sysmon/Operational"

# Check for events
Get-WinEvent -LogName "Microsoft-Windows-Sysmon/Operational" -MaxEvents 1
```

### PowerShell Logging Not Working

```powershell
# Verify registry settings
Get-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging"
Get-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging"

# Check for events
Get-WinEvent -LogName "Microsoft-Windows-PowerShell/Operational" -MaxEvents 1
```

### Common Fixes

```powershell
# Restart agent
Restart-Service WazuhSvc

# Re-register agent (if needed)
& "C:\Program Files (x86)\ossec-agent\agent-auth.exe" -m 192.168.1.100

# Clear agent cache
Stop-Service WazuhSvc
Remove-Item "C:\Program Files (x86)\ossec-agent\queue\*" -Recurse -Force
Start-Service WazuhSvc
```

---

## Quick Reference

### Important Paths

| Path | Description |
|------|-------------|
| `C:\Program Files (x86)\ossec-agent\` | Wazuh agent installation |
| `C:\Program Files (x86)\ossec-agent\ossec.conf` | Agent configuration |
| `C:\Program Files (x86)\ossec-agent\ossec.log` | Agent log file |
| `C:\Tools\Sysmon\` | Sysmon installation |
| `C:\PSTranscripts\` | PowerShell transcript logs |

### Service Commands

```powershell
# Wazuh Agent
Start-Service WazuhSvc
Stop-Service WazuhSvc
Restart-Service WazuhSvc
Get-Service WazuhSvc

# Sysmon
Start-Service Sysmon64
Stop-Service Sysmon64
Get-Service Sysmon64
```

### Event IDs to Monitor

| Source | Event ID | Description |
|--------|----------|-------------|
| Sysmon | 1 | Process creation |
| Sysmon | 3 | Network connection |
| Sysmon | 7 | Image loaded |
| Sysmon | 8 | CreateRemoteThread |
| Sysmon | 10 | Process access |
| Sysmon | 11 | File created |
| Sysmon | 12-14 | Registry events |
| Sysmon | 22 | DNS query |
| PowerShell | 4103 | Module logging |
| PowerShell | 4104 | Script block logging |
| Security | 4624 | Successful logon |
| Security | 4625 | Failed logon |
| Security | 4688 | Process creation |
| Security | 4720 | User account created |

---

## Next Steps

1. ➡️ **[Set up Linux Agent](linux-agent-setup.md)** - Add Linux monitoring
2. ➡️ **[Import Detection Rules](../detections/)** - Add custom detections
3. ➡️ **[Run Attack Simulations](../simulations/attack_simulations.md)** - Test your setup
