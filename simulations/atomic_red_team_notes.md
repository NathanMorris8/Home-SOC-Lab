# 🔴 Atomic Red Team Integration

Atomic Red Team is a library of tests mapped to MITRE ATT&CK that security teams can use to validate their detection capabilities.

---

## 📋 Table of Contents

- [What is Atomic Red Team?](#what-is-atomic-red-team)
- [Installation](#installation)
- [Basic Usage](#basic-usage)
- [Recommended Tests](#recommended-tests)
- [Wazuh Integration](#wazuh-integration)
- [Best Practices](#best-practices)

---

## What is Atomic Red Team?

Atomic Red Team is:
- **Open source** library of attack simulations
- **Mapped to MITRE ATT&CK** framework
- **Small, focused tests** (atomics) for specific techniques
- **Platform support** for Windows, Linux, macOS

**Official Repository:** https://github.com/redcanaryco/atomic-red-team

---

## Installation

### Windows (PowerShell)

```powershell
# Install Invoke-AtomicRedTeam module
IEX (IWR 'https://raw.githubusercontent.com/redcanaryco/invoke-atomicredteam/master/install-atomicredteam.ps1' -UseBasicParsing);

# Install with atomics
Install-AtomicRedTeam -getAtomics -Force

# Or manually
Install-Module -Name invoke-atomicredteam -Scope CurrentUser -Force
Import-Module invoke-atomicredteam
```

### Linux

```bash
# Clone repository
git clone https://github.com/redcanaryco/atomic-red-team.git

# For Invoke-AtomicRedTeam (PowerShell on Linux)
pwsh -c "Install-Module -Name invoke-atomicredteam -Scope CurrentUser -Force"
```

### Verify Installation

```powershell
# List available techniques
Get-AtomicTechnique | Select-Object -First 10

# Get info on specific technique
Get-AtomicTechnique -TechniqueID T1059.001
```

---

## Basic Usage

### View Available Tests

```powershell
# List all techniques
Get-AtomicTechnique

# List tests for specific technique
Get-AtomicTest -TechniqueID T1059.001

# Show details including test steps
Get-AtomicTest -TechniqueID T1059.001 -ShowDetails
```

### Run Tests

```powershell
# Run specific technique (all tests)
Invoke-AtomicTest T1059.001

# Run specific test number
Invoke-AtomicTest T1059.001 -TestNumbers 1

# Show what would run (dry run)
Invoke-AtomicTest T1059.001 -ShowDetails

# Cleanup after test
Invoke-AtomicTest T1059.001 -Cleanup
```

### Test Output

```powershell
# Get test results
Invoke-AtomicTest T1059.001 -GetPrereqs
Invoke-AtomicTest T1059.001 -CheckPrereqs
```

---

## Recommended Tests

### Tests Mapped to Our Detection Rules

| MITRE ID | Technique | Rule Coverage |
|----------|-----------|---------------|
| T1110 | Brute Force | brute_force.xml |
| T1059.001 | PowerShell | powershell_suspicious.xml |
| T1547.001 | Registry Run Keys | persistence_runkey.xml |
| T1543.003 | Windows Service | service_installation.xml |
| T1136.001 | Local Account | new_user_creation.xml |
| T1021.002 | SMB/Admin Shares | lateral_movement.xml |

### Category: Initial Access / Brute Force (T1110)

```powershell
# View brute force tests
Get-AtomicTest -TechniqueID T1110 -ShowDetails

# Run specific brute force test
Invoke-AtomicTest T1110.001 -TestNumbers 1
```

### Category: Execution / PowerShell (T1059.001)

```powershell
# List PowerShell tests
Get-AtomicTest -TechniqueID T1059.001

# Run encoded command test
Invoke-AtomicTest T1059.001 -TestNumbers 1

# Cleanup
Invoke-AtomicTest T1059.001 -TestNumbers 1 -Cleanup
```

### Category: Persistence / Run Keys (T1547.001)

```powershell
# List persistence tests
Get-AtomicTest -TechniqueID T1547.001 -ShowDetails

# Run Registry Run Key test
Invoke-AtomicTest T1547.001 -TestNumbers 1

# IMPORTANT: Always cleanup
Invoke-AtomicTest T1547.001 -TestNumbers 1 -Cleanup
```

### Category: Persistence / Create Account (T1136.001)

```powershell
# List account creation tests
Get-AtomicTest -TechniqueID T1136.001

# Run local user creation test
Invoke-AtomicTest T1136.001 -TestNumbers 1

# Cleanup
Invoke-AtomicTest T1136.001 -TestNumbers 1 -Cleanup
```

### Category: Privilege Escalation (T1548)

```powershell
# List privilege escalation tests
Get-AtomicTest -TechniqueID T1548 -ShowDetails

# Run specific test
Invoke-AtomicTest T1548.002 -TestNumbers 1

# Cleanup
Invoke-AtomicTest T1548.002 -Cleanup
```

### Category: Lateral Movement (T1021)

```powershell
# List lateral movement tests
Get-AtomicTest -TechniqueID T1021 -ShowDetails

# SMB tests
Get-AtomicTest -TechniqueID T1021.002

# Run test
Invoke-AtomicTest T1021.002 -TestNumbers 1
```

### Category: Defense Evasion (T1562)

```powershell
# List defense evasion tests
Get-AtomicTest -TechniqueID T1562 -ShowDetails

# Run specific test
Invoke-AtomicTest T1562.001 -TestNumbers 1

# Cleanup
Invoke-AtomicTest T1562.001 -Cleanup
```

---

## Wazuh Integration

### Detection Verification Workflow

1. **Identify Technique**: Choose MITRE technique to test
2. **Check Detection Rule**: Verify you have a rule for this technique
3. **Run Atomic Test**: Execute the test
4. **Verify in Wazuh**: Check if alert was generated
5. **Document Results**: Record findings

### Example Workflow

```powershell
# Step 1: Run PowerShell encoded command test
Invoke-AtomicTest T1059.001 -TestNumbers 1

# Step 2: Wait a moment for logs to process

# Step 3: Check Wazuh (on server)
# sudo tail -f /var/ossec/logs/alerts/alerts.json | grep -i "powershell"

# Step 4: Cleanup
Invoke-AtomicTest T1059.001 -TestNumbers 1 -Cleanup
```

### Verification Script

```powershell
# Run test and verify detection
function Test-WazuhDetection {
    param(
        [string]$TechniqueID,
        [int]$TestNumber = 1
    )
    
    Write-Host "[*] Running Atomic Test: $TechniqueID Test #$TestNumber" -ForegroundColor Yellow
    
    # Run test
    Invoke-AtomicTest $TechniqueID -TestNumbers $TestNumber
    
    Write-Host "[*] Test complete. Check Wazuh dashboard for alerts." -ForegroundColor Yellow
    Write-Host "[*] Query: rule.mitre.id: $TechniqueID" -ForegroundColor Cyan
    
    # Prompt for cleanup
    $cleanup = Read-Host "Run cleanup? (y/n)"
    if ($cleanup -eq 'y') {
        Invoke-AtomicTest $TechniqueID -TestNumbers $TestNumber -Cleanup
        Write-Host "[+] Cleanup complete" -ForegroundColor Green
    }
}

# Usage
Test-WazuhDetection -TechniqueID "T1059.001" -TestNumber 1
```

---

## Best Practices

### Safety Guidelines

1. **Isolated Environment**: Only run in lab networks
2. **Snapshot VMs**: Take snapshots before testing
3. **Always Cleanup**: Use `-Cleanup` after tests
4. **Document Everything**: Track what you run
5. **Review First**: Use `-ShowDetails` before running

### Testing Strategy

```
1. Start with low-risk tests (T1059.001 - PowerShell)
2. Progress to persistence (T1547 - Boot/Logon)
3. Test credential access carefully (T1003)
4. Run lateral movement in isolated segments (T1021)
5. Avoid destructive tests in shared environments
```

### Creating Test Reports

```markdown
## Atomic Red Team Test Report

**Date**: YYYY-MM-DD
**Tester**: Name
**Environment**: Home SOC Lab

### Test Summary
| Technique | Test # | Result | Detection |
|-----------|--------|--------|-----------|
| T1059.001 | 1 | ✅ Success | ✅ Detected |
| T1547.001 | 1 | ✅ Success | ✅ Detected |
| T1136.001 | 1 | ✅ Success | ❌ Not Detected |

### Detection Gaps
- T1136.001: Need to add rule for [specific scenario]

### Recommendations
- Add detection for [gap]
- Tune existing rule [ID] to reduce false positives
```

---

## Useful Commands Reference

```powershell
# Get all techniques for a tactic
Get-AtomicTechnique | Where-Object {$_.Tactics -contains "persistence"}

# Run all tests for a technique with logging
Invoke-AtomicTest T1059.001 -LoggingModule "Attire-ExecutionLogger"

# Check prerequisites
Invoke-AtomicTest T1059.001 -CheckPrereqs

# Get prerequisites
Invoke-AtomicTest T1059.001 -GetPrereqs

# Prompt for input arguments
Invoke-AtomicTest T1059.001 -PromptForInputArgs

# Run tests interactively
Invoke-AtomicTest T1059.001 -Interactive
```

---

## Resources

- **Atomic Red Team GitHub**: https://github.com/redcanaryco/atomic-red-team
- **Invoke-AtomicRedTeam**: https://github.com/redcanaryco/invoke-atomicredteam
- **MITRE ATT&CK**: https://attack.mitre.org/
- **Atomic Red Team Wiki**: https://github.com/redcanaryco/atomic-red-team/wiki

