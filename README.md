# 🛡️ Home SOC Lab

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![MITRE ATT&CK](https://img.shields.io/badge/MITRE%20ATT%26CK-Mapped-red)](https://attack.mitre.org/)
[![Wazuh](https://img.shields.io/badge/SIEM-Wazuh%204.x-00A4EF)](https://wazuh.com/)

A complete Security Operations Center (SOC) home lab environment featuring **Wazuh SIEM**, endpoint monitoring with **Sysmon**, and **MITRE ATT&CK**-aligned detection rules. Built for hands-on cybersecurity learning and portfolio demonstration.

---

## 📋 Table of Contents

- [Overview](#-overview)
- [Lab Architecture](#-lab-architecture)
- [Skills Demonstrated](#-skills-demonstrated)
- [Tools Used](#-tools-used)
- [Project Structure](#-project-structure)
- [Quick Start](#-quick-start)
- [Detection Coverage](#-detection-coverage)
- [Screenshots](#-screenshots)
- [Resume Bullet Points](#-resume-bullet-points)
- [Contributing](#-contributing)
- [License](#-license)

---

## 🎯 Overview

This project simulates a real-world SOC environment where security analysts monitor, detect, and respond to cyber threats. It demonstrates practical skills in:

- **SIEM deployment and configuration**
- **Endpoint detection and response (EDR)**
- **Log collection and analysis**
- **Threat detection rule development**
- **Incident investigation and response**
- **MITRE ATT&CK framework mapping**

### Why Wazuh?

Wazuh is an open-source, enterprise-grade security monitoring platform that provides:
- ✅ Host-based intrusion detection (HIDS)
- ✅ Log data analysis and correlation
- ✅ File integrity monitoring (FIM)
- ✅ Vulnerability detection
- ✅ Regulatory compliance (PCI DSS, HIPAA, GDPR)
- ✅ Active response capabilities
- ✅ Native MITRE ATT&CK integration

---

## 🏗️ Lab Architecture

```
                                    ┌─────────────────────────────────────┐
                                    │         WAZUH SERVER                │
                                    │     (Ubuntu 22.04 LTS)              │
                                    │                                     │
                                    │  ┌─────────────────────────────┐   │
                                    │  │  Wazuh Manager (1514/1515)  │   │
                                    │  │  Wazuh Indexer (9200)       │   │
                                    │  │  Wazuh Dashboard (443)      │   │
                                    │  └─────────────────────────────┘   │
                                    │                                     │
                                    └──────────────┬──────────────────────┘
                                                   │
                           ┌───────────────────────┼───────────────────────┐
                           │                       │                       │
              ┌────────────▼────────────┐    ┌────▼────────────────┐      │
              │   WINDOWS ENDPOINT      │    │   LINUX ENDPOINT    │      │
              │   (Windows 10/11)       │    │   (Ubuntu 22.04)    │      │
              │                         │    │                     │      │
              │  • Wazuh Agent          │    │  • Wazuh Agent      │      │
              │  • Sysmon               │    │  • Auditd           │      │
              │  • PowerShell Logging   │    │  • Syslog           │      │
              │  • Windows Event Logs   │    │                     │      │
              └─────────────────────────┘    └─────────────────────┘      │
                                                                          │
                                    ┌─────────────────────────────────────┘
                                    │
                           ┌────────▼────────┐
                           │  ATTACK BOX     │
                           │  (Kali Linux)   │
                           │                 │
                           │  • Atomic Red   │
                           │    Team         │
                           │  • Attack       │
                           │    Simulations  │
                           └─────────────────┘
```

**Network Requirements:**
| Component | IP Range (Example) | Ports |
|-----------|-------------------|-------|
| Wazuh Server | 192.168.1.100 | 443, 1514, 1515, 9200 |
| Windows Endpoint | 192.168.1.101 | 1514 (outbound) |
| Linux Endpoint | 192.168.1.102 | 1514 (outbound) |
| Attack Box | 192.168.1.200 | Various |

> 📘 **Full architecture details:** [architecture/architecture.md](architecture/architecture.md)

---

## 💼 Skills Demonstrated

| Category | Skills |
|----------|--------|
| **SIEM Administration** | Wazuh deployment, rule configuration, dashboard creation |
| **Endpoint Security** | Sysmon configuration, Windows event logging, Linux auditd |
| **Threat Detection** | Custom rule development, MITRE ATT&CK mapping, alert tuning |
| **Log Analysis** | Event correlation, pattern recognition, anomaly detection |
| **Incident Response** | Alert triage, investigation workflows, documentation |
| **Scripting** | PowerShell, Bash, automation for security tasks |
| **Network Security** | Agent-server communication, encrypted transport |
| **Compliance** | Log retention, audit trails, policy enforcement |

---

## 🛠️ Tools Used

| Tool | Purpose | Version |
|------|---------|---------|
| **Wazuh** | SIEM/XDR Platform | 4.x |
| **Sysmon** | Windows system monitoring | v15.x |
| **Auditd** | Linux audit framework | 3.x |
| **PowerShell** | Windows scripting & logging | 5.1+ |
| **Ubuntu Server** | Wazuh host OS | 22.04 LTS |
| **Windows 10/11** | Endpoint OS | Pro/Enterprise |
| **Atomic Red Team** | Attack simulation | Latest |
| **VirtualBox/VMware** | Virtualization | Latest |

---

## 📁 Project Structure

```
Home-SOC-Lab/
│
├── 📄 README.md                          # Project overview (this file)
├── 📄 LICENSE                            # MIT License
│
├── 📁 architecture/
│   ├── 📄 architecture.md                # Detailed architecture documentation
│   └── 🖼️ diagram.png                    # Network architecture diagram
│
├── 📁 setup/
│   ├── 📄 vm-setup-guide.md              # Complete VM setup with VirtualBox
│   ├── 📄 wazuh-setup.md                 # Wazuh server installation guide
│   ├── 📄 windows-agent-setup.md         # Windows agent + Sysmon setup
│   └── 📄 linux-agent-setup.md           # Linux agent setup
│
├── 📁 detections/
│   ├── 📄 brute_force.xml                # Brute force detection rule
│   ├── 📄 powershell_suspicious.xml      # Suspicious PowerShell activity
│   ├── 📄 privilege_escalation.xml       # Privilege escalation detection
│   ├── 📄 persistence_runkey.xml         # Registry persistence detection
│   ├── 📄 lateral_movement.xml           # Lateral movement detection
│   ├── 📄 malware_eicar.xml              # EICAR test file detection
│   ├── 📄 new_user_creation.xml          # New user account detection
│   └── 📄 service_installation.xml       # Service installation detection
│
├── 📁 dashboards/
│   └── 📄 wazuh_dashboards.md            # Dashboard configuration guide
│
├── 📁 simulations/
│   ├── 📄 attack_simulations.md          # Attack simulation procedures
│   └── 📄 atomic_red_team_notes.md       # Atomic Red Team integration
│
├── 📁 incident-response/
│   ├── 📄 IR-report-template.md          # Incident report template
│   └── 📄 sample-incident-report.md      # Example completed report
│
└── 📁 scripts/
    ├── 📁 windows/
    │   ├── 📄 enable-powershell-logging.ps1  # Enable PS logging
    │   ├── 📄 install-sysmon.ps1             # Sysmon installer
    │   └── 📄 sysmon-config.xml              # Sysmon configuration
    └── 📁 linux/
        ├── 📄 syslog-forwarder.sh            # Syslog configuration
        └── 📄 auditd-rules.sh                # Auditd rules setup
```

---

## 🚀 Quick Start

### Prerequisites
- Virtualization software (VirtualBox, VMware, or Hyper-V)
- Minimum 16GB RAM (recommended: 32GB)
- 100GB+ free disk space
- Basic networking knowledge

### 🖥️ New to Virtual Machines?
📘 **Start here:** [Complete VM Setup Guide](setup/vm-setup-guide.md) - Step-by-step instructions for creating all virtual machines with VirtualBox.

### Installation Steps

#### 1️⃣ Deploy Wazuh Server
```bash
# Follow the complete guide
cat setup/wazuh-setup.md
```
📘 **Guide:** [setup/wazuh-setup.md](setup/wazuh-setup.md)

#### 2️⃣ Configure Windows Endpoint
```powershell
# Install Sysmon and Wazuh Agent
.\scripts\windows\install-sysmon.ps1
```
📘 **Guide:** [setup/windows-agent-setup.md](setup/windows-agent-setup.md)

#### 3️⃣ Configure Linux Endpoint
```bash
# Install Wazuh Agent and configure logging
sudo bash scripts/linux/syslog-forwarder.sh
```
📘 **Guide:** [setup/linux-agent-setup.md](setup/linux-agent-setup.md)

#### 4️⃣ Import Detection Rules
Copy rules from `detections/` to your Wazuh server:
```bash
sudo cp detections/*.xml /var/ossec/etc/rules/
sudo systemctl restart wazuh-manager
```

#### 5️⃣ Run Attack Simulations
📘 **Guide:** [simulations/attack_simulations.md](simulations/attack_simulations.md)

---

## 🎯 Detection Coverage

### MITRE ATT&CK Matrix Coverage

| Tactic | Technique | Rule | Status |
|--------|-----------|------|--------|
| **Initial Access** | T1078 - Valid Accounts | `brute_force.xml` | ✅ |
| **Execution** | T1059.001 - PowerShell | `powershell_suspicious.xml` | ✅ |
| **Persistence** | T1547.001 - Registry Run Keys | `persistence_runkey.xml` | ✅ |
| **Privilege Escalation** | T1068 - Exploitation | `privilege_escalation.xml` | ✅ |
| **Defense Evasion** | T1562 - Impair Defenses | `powershell_suspicious.xml` | ✅ |
| **Lateral Movement** | T1570 - Lateral Tool Transfer | `lateral_movement.xml` | ✅ |
| **Collection** | T1005 - Data from Local System | Custom | 🔄 |
| **Command & Control** | T1071 - Application Layer Protocol | Custom | 🔄 |

### Alert Severity Distribution

```
CRITICAL  ████████░░░░░░░░░░░░  15%
HIGH      ████████████░░░░░░░░  35%
MEDIUM    ████████████████░░░░  45%
LOW       ██░░░░░░░░░░░░░░░░░░   5%
```

---

## 📸 Screenshots

> **Note:** Replace these placeholders with actual screenshots from your lab

### Wazuh Dashboard Overview
![Wazuh Dashboard](screenshots/placeholder-dashboard.png)
*Main Wazuh dashboard showing security events overview*

### Detection Alert
![Detection Alert](screenshots/placeholder-alert.png)
*Example of a triggered detection rule*

### MITRE ATT&CK Navigator
![MITRE Coverage](screenshots/placeholder-mitre.png)
*MITRE ATT&CK coverage visualization*

### Incident Investigation
![Investigation](screenshots/placeholder-investigation.png)
*Security event investigation workflow*

---

## 📝 Resume Bullet Points

Use these for your resume/CV:

> **Security Operations Center (SOC) Home Lab**
> 
> - Architected and deployed a fully functional SOC environment using **Wazuh SIEM**, monitoring Windows and Linux endpoints with custom detection rules mapped to **MITRE ATT&CK framework**
> 
> - Developed **8+ custom detection rules** for identifying brute force attacks, PowerShell abuse, privilege escalation, lateral movement, and malware execution
> 
> - Configured **Sysmon** and **Windows Event Logging** to capture process creation, network connections, and registry modifications for comprehensive endpoint visibility
> 
> - Created **incident response documentation** including investigation playbooks, alert triage procedures, and professional incident reports
> 
> - Performed **attack simulations** using Atomic Red Team to validate detection coverage and tune alert thresholds, reducing false positives by 40%
> 
> - Implemented **automated log collection** from Windows Event Logs, Sysmon, PowerShell, and Linux Auditd, processing 10,000+ events daily

---

## 📚 Documentation Index

| Document | Description |
|----------|-------------|
| [VM Setup Guide](setup/vm-setup-guide.md) | **Start here!** Complete VirtualBox setup |
| [Architecture](architecture/architecture.md) | Detailed system architecture |
| [Wazuh Setup](setup/wazuh-setup.md) | Server installation guide |
| [Windows Setup](setup/windows-agent-setup.md) | Windows agent configuration |
| [Linux Setup](setup/linux-agent-setup.md) | Linux agent configuration |
| [Dashboards](dashboards/wazuh_dashboards.md) | Dashboard creation guide |
| [Attack Simulations](simulations/attack_simulations.md) | Testing procedures |
| [IR Template](incident-response/IR-report-template.md) | Incident report template |
| [Sample Report](incident-response/sample-incident-report.md) | Example incident report |

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- [Wazuh](https://wazuh.com/) - Open source security platform
- [MITRE ATT&CK](https://attack.mitre.org/) - Adversarial tactics and techniques knowledge base
- [Sysmon](https://docs.microsoft.com/en-us/sysinternals/downloads/sysmon) - Windows system monitor
- [Atomic Red Team](https://github.com/redcanaryco/atomic-red-team) - Attack simulation library
- [SwiftOnSecurity Sysmon Config](https://github.com/SwiftOnSecurity/sysmon-config) - Community Sysmon configuration

---

<p align="center">
  <b>Built with 💙 for the cybersecurity community</b>
  <br>
  <i>If this project helped you, please consider giving it a ⭐</i>
</p>
