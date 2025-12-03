# 📋 Incident Response Report

## Brute Force Attack Against Windows Workstation

---

## Document Control

| Field | Value |
|-------|-------|
| **Report ID** | IR-2024-01-001 |
| **Classification** | INTERNAL |
| **Created By** | SOC Analyst |
| **Created Date** | 2024-01-15 |
| **Last Updated** | 2024-01-15 |
| **Status** | CLOSED |

---

## 1. Executive Summary

| Item | Details |
|------|---------|
| **Incident Type** | Brute Force Attack |
| **Severity** | High |
| **Impact** | Attempted unauthorized access - No breach confirmed |
| **Status** | Resolved |
| **Detection Date** | 2024-01-15 09:23 UTC |
| **Containment Date** | 2024-01-15 09:45 UTC |
| **Resolution Date** | 2024-01-15 11:30 UTC |

### Key Findings
- External IP address 185.220.101.42 conducted brute force attack against RDP service
- 47 failed login attempts over 15-minute period targeting multiple user accounts
- Attack was detected by Wazuh SIEM and blocked by Windows account lockout policy
- No successful authentication occurred - attack was unsuccessful
- Source IP identified as known Tor exit node

### Immediate Actions Taken
- Blocked source IP at perimeter firewall
- Verified no successful logins from attacker IP
- Reset passwords for targeted accounts as precaution
- Added detection enhancement for similar patterns

---

## 2. Incident Details

### 2.1 Timeline

| Date/Time (UTC) | Event | Source | Analyst |
|-----------------|-------|--------|---------|
| 2024-01-15 09:23 | Initial alert: Multiple failed logins detected | Wazuh Rule 100100 | Auto |
| 2024-01-15 09:25 | SOC analyst acknowledged alert | - | J. Smith |
| 2024-01-15 09:28 | Investigation started | - | J. Smith |
| 2024-01-15 09:35 | Source IP identified as Tor exit node | ThreatIntel | J. Smith |
| 2024-01-15 09:40 | Verified no successful authentication | Security Logs | J. Smith |
| 2024-01-15 09:45 | Firewall block rule implemented | Firewall | J. Smith |
| 2024-01-15 10:15 | Targeted user passwords reset | AD | J. Smith |
| 2024-01-15 11:00 | Post-incident monitoring confirmed no further attempts | Wazuh | J. Smith |
| 2024-01-15 11:30 | Incident closed | - | J. Smith |

### 2.2 Alert Information

| Field | Value |
|-------|-------|
| **Alert ID** | wazuh-alert-1705309380.123456 |
| **Rule ID** | 100100 |
| **Rule Description** | Windows: Possible brute force attack detected - Multiple failed login attempts |
| **Rule Level** | 10 |
| **MITRE ATT&CK Technique** | T1110 - Brute Force |
| **MITRE ATT&CK Tactic** | Credential Access |

### 2.3 Affected Systems

| Hostname | IP Address | OS | Role | Status |
|----------|------------|-----|------|--------|
| WKS-PC01 | 192.168.1.101 | Windows 10 Pro | Workstation | Clean - No compromise |

### 2.4 Affected Users

| Username | Role | Impact | Actions Taken |
|----------|------|--------|---------------|
| jdoe | Standard User | Account lockout | Password reset, lockout cleared |
| admin.local | Local Admin | Targeted (no lockout) | Password reset |
| svc.backup | Service Account | Targeted (no lockout) | Password reset |

---

## 3. Investigation Details

### 3.1 Initial Detection

**How was the incident detected?**
- [x] Wazuh SIEM Alert

**Initial Alert Details:**
```json
{
  "timestamp": "2024-01-15T09:23:00.000Z",
  "rule": {
    "id": "100100",
    "level": 10,
    "description": "Windows: Possible brute force attack detected - 185.220.101.42 - Multiple failed login attempts",
    "mitre": {
      "id": ["T1110", "T1110.001"],
      "tactic": ["Credential Access"]
    }
  },
  "agent": {
    "name": "WKS-PC01",
    "ip": "192.168.1.101"
  },
  "data": {
    "srcip": "185.220.101.42",
    "win.eventdata.logonType": "10",
    "win.eventdata.targetUserName": "jdoe"
  }
}
```

### 3.2 Investigation Steps

#### Step 1: Validate Alert and Gather Context
**Objective:** Confirm the alert is a true positive and understand scope

**Actions:**
- Queried Wazuh for all events from source IP 185.220.101.42
- Checked event count and timeframe of attack
- Identified all targeted usernames

**Findings:**
```
Query: data.srcip: "185.220.101.42" AND @timestamp >= "2024-01-15T09:00:00"

Results:
- Total failed login attempts: 47
- Timeframe: 09:08 to 09:23 (15 minutes)
- Targeted accounts: jdoe (15 attempts), admin.local (18 attempts), 
  svc.backup (14 attempts)
- Logon Type: 10 (RemoteInteractive - RDP)
```

**Conclusion:** Confirmed brute force attack via RDP targeting multiple accounts

---

#### Step 2: Check for Successful Authentication
**Objective:** Determine if attacker successfully logged in

**Actions:**
- Queried for successful logons (Event ID 4624) from source IP
- Reviewed authentication logs for targeted timeframe
- Checked for any Type 10 successful logons

**Findings:**
```
Query: data.srcip: "185.220.101.42" AND data.win.system.eventID: "4624"

Results: 0 events found

Query: data.win.system.eventID: "4624" AND data.win.eventdata.logonType: "10" 
       AND @timestamp >= "2024-01-15T09:00:00"

Results: 0 suspicious logons - only known admin session
```

**Conclusion:** No successful authentication from attacker IP - attack was unsuccessful

---

#### Step 3: Threat Intelligence Lookup
**Objective:** Identify source IP reputation and context

**Actions:**
- Checked IP against threat intelligence feeds
- Queried AbuseIPDB and VirusTotal
- Checked Tor exit node lists

**Findings:**
```
IP: 185.220.101.42

AbuseIPDB:
- Confidence Score: 100%
- Reports: 847
- Categories: Brute Force, SSH, Bad Web Bot

VirusTotal:
- Malicious: 12/91 vendors
- Known Tor Exit Node: Yes

Shodan:
- Open Ports: 22, 80, 443, 9001
- Tor Exit Node indicator confirmed
```

**Conclusion:** Source is a known malicious Tor exit node commonly used for brute force attacks

---

#### Step 4: Review System for Compromise Indicators
**Objective:** Ensure target system was not compromised

**Actions:**
- Reviewed Sysmon process creation logs on WKS-PC01
- Checked for new scheduled tasks or services
- Reviewed registry run key modifications
- Checked user account changes

**Findings:**
```
Process Creation (Sysmon Event 1) - Last 24h:
- No suspicious processes detected
- No PowerShell encoded commands
- No unusual parent-child process relationships

Scheduled Tasks:
- No new tasks created

Registry Run Keys:
- No modifications detected

User Accounts:
- No new accounts created
- No group membership changes
```

**Conclusion:** No indicators of compromise on target system

---

### 3.3 Indicators of Compromise (IOCs)

#### IP Addresses
| IP Address | Context | Action |
|------------|---------|--------|
| 185.220.101.42 | Attacker source (Tor exit node) | Blocked at firewall |

#### Domains/URLs
*None identified*

#### File Hashes
*None - attack did not involve malware*

#### User Accounts
| Account | Context | Action |
|---------|---------|--------|
| jdoe | Targeted - locked out | Password reset |
| admin.local | Targeted | Password reset |
| svc.backup | Targeted | Password reset |

---

## 4. Root Cause Analysis

### 4.1 Attack Vector
The attacker used the Tor network to anonymize their connection and conducted a brute force attack against the RDP service (TCP 3389) exposed to the internet. The attacker attempted common usernames and likely used a password dictionary.

### 4.2 Vulnerabilities Exploited
| Vulnerability | Description | Remediation |
|---------------|-------------|-------------|
| RDP Exposed to Internet | RDP port 3389 accessible from external networks | Implement VPN requirement for remote access |
| Weak Account Lockout | Account lockout at 5 attempts may be too high | Consider reducing to 3 attempts |

### 4.3 Contributing Factors
- RDP service exposed directly to internet without VPN
- No geo-blocking for known malicious regions
- No network-level brute force protection (rate limiting)

---

## 5. Containment & Remediation

### 5.1 Containment Actions

| Action | Date/Time | Performed By | Status |
|--------|-----------|--------------|--------|
| Block source IP at firewall | 2024-01-15 09:45 | J. Smith | Complete |
| Verify no active sessions from attacker | 2024-01-15 09:50 | J. Smith | Complete |

### 5.2 Eradication Actions

| Action | Date/Time | Performed By | Status |
|--------|-----------|--------------|--------|
| Reset password for jdoe | 2024-01-15 10:00 | J. Smith | Complete |
| Reset password for admin.local | 2024-01-15 10:05 | J. Smith | Complete |
| Reset password for svc.backup | 2024-01-15 10:10 | J. Smith | Complete |
| Clear account lockout for jdoe | 2024-01-15 10:15 | J. Smith | Complete |

### 5.3 Recovery Actions

| Action | Date/Time | Performed By | Status |
|--------|-----------|--------------|--------|
| Monitor for continued attack attempts | 2024-01-15 10:30 | J. Smith | Complete |
| Verify normal operations resumed | 2024-01-15 11:00 | J. Smith | Complete |

---

## 6. Impact Assessment

### 6.1 Business Impact
- **Operational Impact:** Minimal - one user temporarily locked out for ~1 hour
- **Financial Impact:** None - no breach or service disruption
- **Reputational Impact:** None - attack unsuccessful
- **Regulatory/Compliance Impact:** None - no data exposure

### 6.2 Data Impact
- **Data Accessed:** No
- **Data Exfiltrated:** No
- **Data Modified:** No
- **Data Types Affected:** N/A
- **Number of Records:** N/A

---

## 7. Lessons Learned

### 7.1 What Went Well
- Wazuh detection rules identified the attack within minutes
- SOC analyst responded quickly to the alert
- Account lockout policy prevented successful brute force
- Investigation was thorough and documented

### 7.2 What Could Be Improved
- RDP should not be directly exposed to internet
- Alert threshold could be lowered for faster detection
- Geo-blocking would have prevented this attack

### 7.3 Recommendations

| Recommendation | Priority | Owner | Due Date |
|----------------|----------|-------|----------|
| Implement VPN requirement for RDP access | High | IT Ops | 2024-01-31 |
| Add geo-blocking for Tor exit nodes | High | Security | 2024-01-22 |
| Reduce brute force alert threshold to 3 attempts | Medium | SOC | 2024-01-17 |
| Implement RDP rate limiting at firewall | Medium | IT Ops | 2024-02-15 |
| Review and update password policy | Low | IT Ops | 2024-02-28 |

---

## 8. Appendices

### Appendix A: Raw Log Data

**Sample Failed Login Events:**
```json
{
  "timestamp": "2024-01-15T09:15:23.456Z",
  "agent": {"name": "WKS-PC01"},
  "data": {
    "win": {
      "system": {"eventID": "4625"},
      "eventdata": {
        "targetUserName": "admin.local",
        "logonType": "10",
        "ipAddress": "185.220.101.42",
        "status": "0xc000006d",
        "subStatus": "0xc000006a"
      }
    }
  }
}
```

Status 0xc000006d = STATUS_LOGON_FAILURE
SubStatus 0xc000006a = STATUS_WRONG_PASSWORD

### Appendix B: Firewall Block Rule

```
Rule Name: Block-Attacker-185.220.101.42
Source IP: 185.220.101.42
Destination: Any
Action: Deny
Log: Yes
Created: 2024-01-15 09:45 UTC
```

### Appendix C: Threat Intelligence Report

```
IP: 185.220.101.42
Organization: Tor Exit Node
Country: Germany
ISP: Hetzner Online GmbH

Threat Reports:
- AbuseIPDB: 847 reports, 100% confidence malicious
- Last reported: 2024-01-15
- Categories: Brute Force (562), SSH (203), Web Attack (82)
```

---

## 9. Sign-Off

| Role | Name | Signature | Date |
|------|------|-----------|------|
| Analyst | J. Smith | J. Smith | 2024-01-15 |
| Reviewer | M. Johnson | M. Johnson | 2024-01-15 |
| SOC Manager | K. Williams | K. Williams | 2024-01-15 |

---

*This report demonstrates a complete incident response workflow for a detected brute force attack in a SOC environment. The incident was successfully detected, investigated, contained, and documented following standard IR procedures.*

