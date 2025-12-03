# 📋 Incident Response Report Template

---

## Document Control

| Field | Value |
|-------|-------|
| **Report ID** | IR-YYYY-MM-###  |
| **Classification** | [CONFIDENTIAL / INTERNAL / PUBLIC] |
| **Created By** | [Analyst Name] |
| **Created Date** | YYYY-MM-DD |
| **Last Updated** | YYYY-MM-DD |
| **Status** | [OPEN / INVESTIGATING / CONTAINED / CLOSED] |

---

## 1. Executive Summary

*Provide a brief, non-technical summary suitable for management.*

| Item | Details |
|------|---------|
| **Incident Type** | [Malware / Phishing / Brute Force / Data Breach / etc.] |
| **Severity** | [Critical / High / Medium / Low] |
| **Impact** | [Brief description of business impact] |
| **Status** | [Current status] |
| **Detection Date** | YYYY-MM-DD HH:MM |
| **Containment Date** | YYYY-MM-DD HH:MM |
| **Resolution Date** | YYYY-MM-DD HH:MM (if resolved) |

### Key Findings
- Finding 1
- Finding 2
- Finding 3

### Immediate Actions Taken
- Action 1
- Action 2

---

## 2. Incident Details

### 2.1 Timeline

| Date/Time | Event | Source | Analyst |
|-----------|-------|--------|---------|
| YYYY-MM-DD HH:MM | Initial alert triggered | Wazuh Rule ID | [Name] |
| YYYY-MM-DD HH:MM | Investigation started | - | [Name] |
| YYYY-MM-DD HH:MM | [Event description] | [Source] | [Name] |
| YYYY-MM-DD HH:MM | Containment actions taken | - | [Name] |
| YYYY-MM-DD HH:MM | Incident resolved | - | [Name] |

### 2.2 Alert Information

| Field | Value |
|-------|-------|
| **Alert ID** | [Wazuh Alert ID] |
| **Rule ID** | [e.g., 100100] |
| **Rule Description** | [Description from rule] |
| **Rule Level** | [e.g., 12] |
| **MITRE ATT&CK Technique** | [e.g., T1110 - Brute Force] |
| **MITRE ATT&CK Tactic** | [e.g., Credential Access] |

### 2.3 Affected Systems

| Hostname | IP Address | OS | Role | Status |
|----------|------------|-----|------|--------|
| [hostname] | [IP] | [OS] | [Server/Workstation] | [Affected/Contained/Clean] |

### 2.4 Affected Users

| Username | Role | Impact | Actions Taken |
|----------|------|--------|---------------|
| [username] | [role] | [description] | [password reset, etc.] |

---

## 3. Investigation Details

### 3.1 Initial Detection

**How was the incident detected?**
- [ ] Wazuh SIEM Alert
- [ ] User Report
- [ ] Third Party Notification
- [ ] Proactive Hunting
- [ ] Other: ________________

**Initial Alert Details:**
```
[Paste relevant log entries or alert data]
```

### 3.2 Investigation Steps

#### Step 1: [Title]
**Objective:** [What you were trying to determine]

**Actions:**
- [Action 1]
- [Action 2]

**Findings:**
```
[Relevant data/logs]
```

**Conclusion:** [What this step revealed]

---

#### Step 2: [Title]
**Objective:** [What you were trying to determine]

**Actions:**
- [Action 1]
- [Action 2]

**Findings:**
```
[Relevant data/logs]
```

**Conclusion:** [What this step revealed]

---

### 3.3 Indicators of Compromise (IOCs)

#### IP Addresses
| IP Address | Context | Action |
|------------|---------|--------|
| [IP] | [Attacker source] | [Blocked at firewall] |

#### Domains/URLs
| Domain/URL | Context | Action |
|------------|---------|--------|
| [domain] | [C2 server] | [Blocked] |

#### File Hashes
| Hash (SHA256) | Filename | Context |
|---------------|----------|---------|
| [hash] | [filename] | [Malware] |

#### User Accounts
| Account | Context | Action |
|---------|---------|--------|
| [account] | [Compromised] | [Disabled] |

#### Registry Keys
| Registry Key | Context |
|--------------|---------|
| [key] | [Persistence mechanism] |

---

## 4. Root Cause Analysis

### 4.1 Attack Vector
*How did the attacker gain initial access?*

[Description of initial access method]

### 4.2 Vulnerabilities Exploited
| Vulnerability | Description | Remediation |
|---------------|-------------|-------------|
| [CVE/Description] | [Details] | [Fix] |

### 4.3 Contributing Factors
- Factor 1: [e.g., Weak password policy]
- Factor 2: [e.g., Missing security patches]
- Factor 3: [e.g., Insufficient monitoring]

---

## 5. Containment & Remediation

### 5.1 Containment Actions

| Action | Date/Time | Performed By | Status |
|--------|-----------|--------------|--------|
| [Action description] | YYYY-MM-DD HH:MM | [Name] | Complete |

### 5.2 Eradication Actions

| Action | Date/Time | Performed By | Status |
|--------|-----------|--------------|--------|
| [Action description] | YYYY-MM-DD HH:MM | [Name] | Complete |

### 5.3 Recovery Actions

| Action | Date/Time | Performed By | Status |
|--------|-----------|--------------|--------|
| [Action description] | YYYY-MM-DD HH:MM | [Name] | Complete |

---

## 6. Impact Assessment

### 6.1 Business Impact
- **Operational Impact:** [Description]
- **Financial Impact:** [Estimated cost if applicable]
- **Reputational Impact:** [Description]
- **Regulatory/Compliance Impact:** [Description]

### 6.2 Data Impact
- **Data Accessed:** [Yes/No/Unknown]
- **Data Exfiltrated:** [Yes/No/Unknown]
- **Data Modified:** [Yes/No/Unknown]
- **Data Types Affected:** [PII/PHI/Financial/etc.]
- **Number of Records:** [If applicable]

---

## 7. Lessons Learned

### 7.1 What Went Well
- [Positive aspect 1]
- [Positive aspect 2]

### 7.2 What Could Be Improved
- [Improvement area 1]
- [Improvement area 2]

### 7.3 Recommendations

| Recommendation | Priority | Owner | Due Date |
|----------------|----------|-------|----------|
| [Recommendation 1] | High | [Team/Person] | YYYY-MM-DD |
| [Recommendation 2] | Medium | [Team/Person] | YYYY-MM-DD |
| [Recommendation 3] | Low | [Team/Person] | YYYY-MM-DD |

---

## 8. Appendices

### Appendix A: Raw Log Data
```
[Include relevant log excerpts]
```

### Appendix B: Screenshots
*[Include relevant screenshots with descriptions]*

### Appendix C: Communication Log
| Date/Time | From | To | Summary |
|-----------|------|-----|---------|
| YYYY-MM-DD | [Name] | [Recipient] | [Summary] |

### Appendix D: Evidence Inventory
| Evidence ID | Description | Location | Hash |
|-------------|-------------|----------|------|
| E001 | [Description] | [Path/Location] | [SHA256] |

---

## 9. Sign-Off

| Role | Name | Signature | Date |
|------|------|-----------|------|
| Analyst | | | |
| Reviewer | | | |
| Manager | | | |

---

*This report is confidential and intended for authorized personnel only.*

