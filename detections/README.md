# 🎯 Wazuh Detection Rules

This directory contains custom Wazuh detection rules aligned with the MITRE ATT&CK framework.

## 📋 Rule Files

| File | MITRE Technique | Description |
|------|-----------------|-------------|
| `brute_force.xml` | T1110 | Detects password guessing and brute force attacks |
| `powershell_suspicious.xml` | T1059.001 | Detects malicious PowerShell usage |
| `privilege_escalation.xml` | T1068, T1548 | Detects privilege escalation attempts |
| `persistence_runkey.xml` | T1547.001 | Detects registry-based persistence |
| `lateral_movement.xml` | T1021, T1570 | Detects lateral movement (PsExec, WMI, etc.) |
| `malware_eicar.xml` | T1204 | Detects EICAR test file and AV alerts |
| `new_user_creation.xml` | T1136 | Detects new account creation |
| `service_installation.xml` | T1543.003 | Detects new service installations |

## 🔧 Installation

### Copy Rules to Wazuh Server

```bash
# SSH to your Wazuh server
sudo cp *.xml /var/ossec/etc/rules/

# Set correct permissions
sudo chown wazuh:wazuh /var/ossec/etc/rules/*.xml
sudo chmod 640 /var/ossec/etc/rules/*.xml

# Verify rules syntax
sudo /var/ossec/bin/wazuh-logtest

# Restart Wazuh manager to load rules
sudo systemctl restart wazuh-manager
```

### Verify Rules are Loaded

```bash
# Check manager logs for errors
sudo tail -f /var/ossec/logs/ossec.log | grep -i "rule"

# List loaded rules
sudo /var/ossec/bin/wazuh-control info
```

## 📊 Rule ID Ranges

| Range | Category |
|-------|----------|
| 100100-100199 | Brute Force Detection |
| 100200-100299 | PowerShell Suspicious Activity |
| 100300-100399 | Privilege Escalation |
| 100400-100499 | Persistence (Registry/Startup) |
| 100500-100599 | Lateral Movement |
| 100600-100699 | Malware/AV Detection |
| 100700-100799 | Account Creation |
| 100800-100899 | Service Installation |

## 🎯 MITRE ATT&CK Coverage

### Tactics Covered

- **Initial Access**: T1078 (Valid Accounts)
- **Execution**: T1059 (Command and Scripting Interpreter)
- **Persistence**: T1547 (Boot/Logon Autostart), T1543 (System Services)
- **Privilege Escalation**: T1548 (Abuse Elevation Control), T1068 (Exploitation)
- **Defense Evasion**: T1562 (Impair Defenses), T1027 (Obfuscation)
- **Credential Access**: T1110 (Brute Force)
- **Lateral Movement**: T1021 (Remote Services), T1570 (Tool Transfer)

## 🧪 Testing Rules

Each rule file includes testing instructions at the bottom. See `simulations/attack_simulations.md` for comprehensive testing procedures.

### Quick Test

```bash
# Generate a test event (brute force simulation)
# On Windows target:
runas /user:fakeuser cmd
# Enter wrong password 5+ times

# Check for alerts in Wazuh Dashboard
# Filter: rule.id: 100100
```

## 📝 Rule Structure

Each rule follows this format:

```xml
<rule id="100XXX" level="10">
  <if_sid>parent_rule_id</if_sid>
  <field name="field_name">pattern</field>
  <description>Rule description</description>
  <mitre>
    <id>TXXXX</id>
  </mitre>
  <group>group1,group2,</group>
</rule>
```

### Alert Levels

| Level | Severity | Use Case |
|-------|----------|----------|
| 0-4 | Low | Informational events |
| 5-7 | Medium | Suspicious activity |
| 8-10 | High | Likely malicious |
| 11-14 | Critical | Active attack |
| 15 | Maximum | Emergency response |

## 🔄 Customization

### Adding New Rules

1. Copy an existing rule file as template
2. Assign unique rule IDs (check existing ranges)
3. Test with `wazuh-logtest`
4. Document MITRE mapping
5. Add testing procedures

### Tuning Existing Rules

Common adjustments:
- Modify `frequency` and `timeframe` for threshold rules
- Add `<same_source_ip />` or `<different_source_ip />`
- Adjust alert `level` based on environment
- Add exceptions with `<if_matched_sid>` exclusions

## 📚 Resources

- [Wazuh Rule Syntax](https://documentation.wazuh.com/current/user-manual/ruleset/ruleset-xml-syntax/rules.html)
- [MITRE ATT&CK Framework](https://attack.mitre.org/)
- [Wazuh Ruleset GitHub](https://github.com/wazuh/wazuh-ruleset)
