# 🏗️ SOC Lab Architecture

This document provides a comprehensive overview of the Home SOC Lab architecture, explaining how each component interacts, the data flow, and the security considerations.

---

## 📋 Table of Contents

- [Architecture Overview](#architecture-overview)
- [Component Details](#component-details)
- [Network Topology](#network-topology)
- [Data Flow](#data-flow)
- [Port Reference](#port-reference)
- [Log Types Collected](#log-types-collected)
- [MITRE ATT&CK Mapping](#mitre-attck-mapping)
- [Why Wazuh?](#why-wazuh)
- [Security Considerations](#security-considerations)

---

## Architecture Overview

The Home SOC Lab consists of four primary components:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              SOC LAB ARCHITECTURE                           │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│    ┌─────────────────────────────────────────────────────────────────┐     │
│    │                    WAZUH SERVER (Central SIEM)                   │     │
│    │                      Ubuntu 22.04 LTS                            │     │
│    │  ┌───────────────┐ ┌───────────────┐ ┌───────────────────────┐  │     │
│    │  │ Wazuh Manager │ │ Wazuh Indexer │ │   Wazuh Dashboard     │  │     │
│    │  │  (Analysis)   │ │  (Storage)    │ │   (Visualization)     │  │     │
│    │  │  Port: 1514   │ │  Port: 9200   │ │   Port: 443           │  │     │
│    │  │  Port: 1515   │ │               │ │                       │  │     │
│    │  └───────────────┘ └───────────────┘ └───────────────────────┘  │     │
│    └─────────────────────────────────────────────────────────────────┘     │
│                                    ▲                                        │
│                                    │ Encrypted Agent Communication          │
│                    ┌───────────────┼───────────────┐                       │
│                    │               │               │                        │
│    ┌───────────────▼───┐   ┌──────▼──────┐   ┌───▼─────────────────┐      │
│    │  WINDOWS ENDPOINT │   │   LINUX     │   │    ATTACK BOX       │      │
│    │   Windows 10/11   │   │  ENDPOINT   │   │   (Kali Linux)      │      │
│    │                   │   │ Ubuntu 22.04│   │                     │      │
│    │ • Wazuh Agent     │   │             │   │ • Atomic Red Team   │      │
│    │ • Sysmon          │   │ • Wazuh     │   │ • Attack Scripts    │      │
│    │ • PowerShell Logs │   │   Agent     │   │ • Penetration       │      │
│    │ • Windows Events  │   │ • Auditd    │   │   Testing Tools     │      │
│    │                   │   │ • Syslog    │   │                     │      │
│    └───────────────────┘   └─────────────┘   └─────────────────────┘      │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Component Details

### 1. Wazuh Server

The central security monitoring platform running three integrated components:

| Component | Function | Resources |
|-----------|----------|-----------|
| **Wazuh Manager** | Receives agent data, analyzes logs, triggers alerts, runs active response | 4+ CPU cores, 8GB RAM |
| **Wazuh Indexer** | Stores and indexes security events (OpenSearch-based) | 4+ CPU cores, 8GB RAM, 50GB+ storage |
| **Wazuh Dashboard** | Web interface for visualization and investigation | 2+ CPU cores, 4GB RAM |

**Minimum Server Requirements:**
- **CPU:** 4 cores (8 recommended)
- **RAM:** 16GB (32GB recommended)
- **Storage:** 100GB SSD (scales with log retention)
- **OS:** Ubuntu 22.04 LTS

### 2. Windows Endpoint

A Windows workstation configured for comprehensive security monitoring:

| Component | Purpose |
|-----------|---------|
| **Wazuh Agent** | Collects and forwards logs to Wazuh Manager |
| **Sysmon** | Advanced process, network, and file monitoring |
| **PowerShell Logging** | Script block logging, module logging, transcription |
| **Windows Event Logs** | Security, System, Application events |

**Key Event Sources:**
- Security Event Log (Authentication, Authorization)
- Sysmon (Process, Network, Registry, File)
- PowerShell Operational Log
- Windows Defender logs

### 3. Linux Endpoint

A Linux server configured for security event collection:

| Component | Purpose |
|-----------|---------|
| **Wazuh Agent** | Collects and forwards logs to Wazuh Manager |
| **Auditd** | Linux audit framework for system call monitoring |
| **Syslog** | System and application logging |
| **File Integrity Monitoring** | Detects changes to critical files |

**Key Event Sources:**
- `/var/log/auth.log` (Authentication)
- `/var/log/syslog` (System events)
- Audit logs (System calls, file access)
- Application logs

### 4. Attack Box (Optional)

A Kali Linux system for running attack simulations:

| Tool | Purpose |
|------|---------|
| **Atomic Red Team** | MITRE ATT&CK-based attack simulation |
| **Metasploit** | Penetration testing framework |
| **Hydra** | Brute force testing |
| **Custom Scripts** | Specific attack scenarios |

---

## Network Topology

### Recommended Network Configuration

```
                    Internet
                        │
                        ▼
                ┌───────────────┐
                │    Router     │
                │  192.168.1.1  │
                └───────┬───────┘
                        │
        ┌───────────────┼───────────────┐
        │               │               │
        ▼               ▼               ▼
┌───────────────┐ ┌───────────┐ ┌───────────────┐
│ SOC VLAN 10   │ │ MGMT VLAN │ │  LAB VLAN 20  │
│ 192.168.10.0  │ │   30      │ │ 192.168.20.0  │
│    /24        │ │           │ │     /24       │
│               │ │           │ │               │
│ Wazuh Server  │ │ Your PC   │ │ Win Endpoint  │
│ .10           │ │           │ │ .101          │
│               │ │           │ │               │
│               │ │           │ │ Linux Endpoint│
│               │ │           │ │ .102          │
│               │ │           │ │               │
│               │ │           │ │ Attack Box    │
│               │ │           │ │ .200          │
└───────────────┘ └───────────┘ └───────────────┘
```

### Simplified Single Network

For beginners, all systems can be on the same network:

| System | IP Address | Purpose |
|--------|------------|---------|
| Wazuh Server | 192.168.1.100 | SIEM |
| Windows Endpoint | 192.168.1.101 | Monitoring target |
| Linux Endpoint | 192.168.1.102 | Monitoring target |
| Attack Box | 192.168.1.200 | Attack simulation |

---

## Data Flow

### Agent-to-Manager Communication

```
┌──────────────────┐                           ┌──────────────────┐
│  ENDPOINT        │                           │  WAZUH SERVER    │
│                  │                           │                  │
│  ┌────────────┐  │    1. Agent Registration  │  ┌────────────┐  │
│  │   Wazuh    │──┼───────────────────────────┼─▶│   Wazuh    │  │
│  │   Agent    │  │    Port 1515 (TCP/SSL)    │  │   Manager  │  │
│  │            │  │                           │  │            │  │
│  │            │  │    2. Event Transmission  │  │            │  │
│  │            │──┼───────────────────────────┼─▶│            │  │
│  │            │  │    Port 1514 (TCP/UDP)    │  │            │  │
│  └────────────┘  │                           │  └─────┬──────┘  │
│                  │                           │        │         │
│  ┌────────────┐  │                           │        ▼         │
│  │   Event    │  │                           │  ┌────────────┐  │
│  │   Sources  │  │                           │  │   Wazuh    │  │
│  │            │  │                           │  │   Indexer  │  │
│  │ • Sysmon   │  │                           │  │            │  │
│  │ • EventLog │  │                           │  └─────┬──────┘  │
│  │ • Auditd   │  │                           │        │         │
│  └────────────┘  │                           │        ▼         │
│                  │                           │  ┌────────────┐  │
└──────────────────┘                           │  │  Dashboard │  │
                                               │  │  (Web UI)  │  │
                                               │  └────────────┘  │
                                               └──────────────────┘
```

### Event Processing Pipeline

```
1. LOG GENERATION          2. COLLECTION           3. TRANSMISSION
   ┌─────────────┐         ┌─────────────┐         ┌─────────────┐
   │ Windows     │         │ Wazuh Agent │         │  Encrypted  │
   │ Event Log   │────────▶│ Collects &  │────────▶│  Transport  │
   │ Sysmon      │         │ Parses Logs │         │  to Manager │
   └─────────────┘         └─────────────┘         └─────────────┘
                                                          │
                                                          ▼
4. ANALYSIS                5. STORAGE              6. VISUALIZATION
   ┌─────────────┐         ┌─────────────┐         ┌─────────────┐
   │ Rule        │         │ Wazuh       │         │ Dashboard   │
   │ Matching &  │────────▶│ Indexer     │────────▶│ Queries &   │
   │ Alerting    │         │ (OpenSearch)│         │ Displays    │
   └─────────────┘         └─────────────┘         └─────────────┘
```

---

## Port Reference

### Wazuh Server Ports

| Port | Protocol | Direction | Service | Description |
|------|----------|-----------|---------|-------------|
| **1514** | TCP/UDP | Inbound | Agent Communication | Event reception from agents |
| **1515** | TCP | Inbound | Agent Enrollment | Agent registration |
| **1516** | TCP | Inbound | Cluster | Wazuh cluster communication |
| **55000** | TCP | Inbound | API | Wazuh RESTful API |
| **9200** | TCP | Local | Indexer | OpenSearch data port |
| **9300** | TCP | Local | Indexer | OpenSearch node communication |
| **443** | TCP | Inbound | Dashboard | Web interface (HTTPS) |

### Firewall Rules (UFW Example)

```bash
# On Wazuh Server
sudo ufw allow 1514/tcp   # Agent events
sudo ufw allow 1514/udp   # Agent events (UDP)
sudo ufw allow 1515/tcp   # Agent enrollment
sudo ufw allow 443/tcp    # Dashboard access
sudo ufw allow 55000/tcp  # API access
```

---

## Log Types Collected

### Windows Logs

| Log Source | Event IDs | Detection Use Cases |
|------------|-----------|---------------------|
| **Security** | 4624, 4625, 4648 | Login success/failure, explicit credentials |
| **Security** | 4720, 4722, 4732 | User/group creation and modification |
| **Security** | 4688 | Process creation (if enabled) |
| **Sysmon** | 1 | Process creation with command line |
| **Sysmon** | 3 | Network connections |
| **Sysmon** | 7 | Image loaded (DLL) |
| **Sysmon** | 8 | CreateRemoteThread |
| **Sysmon** | 10 | Process access |
| **Sysmon** | 11 | File creation |
| **Sysmon** | 12, 13, 14 | Registry modifications |
| **Sysmon** | 22 | DNS queries |
| **PowerShell** | 4103, 4104 | Module and script block logging |

### Linux Logs

| Log Source | Path | Detection Use Cases |
|------------|------|---------------------|
| **Auth Log** | `/var/log/auth.log` | SSH, sudo, authentication |
| **Syslog** | `/var/log/syslog` | System events, services |
| **Audit** | `/var/log/audit/audit.log` | System calls, file access |
| **Secure** | `/var/log/secure` | Security events (RHEL) |
| **Apache** | `/var/log/apache2/` | Web server access/errors |
| **Nginx** | `/var/log/nginx/` | Web server access/errors |

---

## MITRE ATT&CK Mapping

This lab provides detection coverage for the following ATT&CK tactics and techniques:

### Tactic Coverage

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        MITRE ATT&CK COVERAGE                            │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                         │
│  INITIAL      EXECUTION    PERSISTENCE   PRIVILEGE    DEFENSE          │
│  ACCESS                                  ESCALATION   EVASION           │
│  ┌─────┐      ┌─────┐      ┌─────┐      ┌─────┐      ┌─────┐           │
│  │ ███ │      │ ███ │      │ ███ │      │ ███ │      │ ██░ │           │
│  │ ███ │      │ ███ │      │ ███ │      │ ███ │      │ ██░ │           │
│  │ ██░ │      │ ███ │      │ ███ │      │ ██░ │      │ █░░ │           │
│  └─────┘      └─────┘      └─────┘      └─────┘      └─────┘           │
│    70%          85%          80%          75%          50%             │
│                                                                         │
│  CREDENTIAL   DISCOVERY    LATERAL      COLLECTION   COMMAND &         │
│  ACCESS                    MOVEMENT                  CONTROL           │
│  ┌─────┐      ┌─────┐      ┌─────┐      ┌─────┐      ┌─────┐           │
│  │ ███ │      │ ██░ │      │ ███ │      │ ██░ │      │ █░░ │           │
│  │ ███ │      │ █░░ │      │ ██░ │      │ █░░ │      │ █░░ │           │
│  │ ██░ │      │ █░░ │      │ █░░ │      │ █░░ │      │ ░░░ │           │
│  └─────┘      └─────┘      └─────┘      └─────┘      └─────┘           │
│    75%          40%          65%          40%          30%             │
│                                                                         │
│  ███ = Covered  ██░ = Partial  █░░ = Limited  ░░░ = Planned            │
│                                                                         │
└─────────────────────────────────────────────────────────────────────────┘
```

### Key Techniques Detected

| Technique ID | Name | Detection Method |
|--------------|------|------------------|
| T1110 | Brute Force | Multiple failed logins from same source |
| T1059.001 | PowerShell | Suspicious PowerShell commands, encoded scripts |
| T1547.001 | Registry Run Keys | Registry modifications to Run/RunOnce |
| T1078 | Valid Accounts | Unusual login patterns, service accounts |
| T1021.002 | SMB/Windows Admin Shares | PsExec usage, remote service creation |
| T1543.003 | Windows Service | New service installation |
| T1136 | Create Account | New local user creation |
| T1204 | User Execution | EICAR test file, suspicious file execution |

---

## Why Wazuh?

### Comparison with Alternatives

| Feature | Wazuh | Elastic Stack | Splunk |
|---------|-------|---------------|--------|
| **Cost** | Free & Open Source | Free (Basic) | Enterprise $$ |
| **SIEM Capabilities** | Built-in | Requires configuration | Built-in |
| **Agent-Based** | Yes | Beats (separate) | Yes |
| **MITRE ATT&CK** | Native integration | Manual mapping | Add-on |
| **Compliance** | Built-in (PCI, HIPAA) | Manual | Add-ons |
| **Active Response** | Yes | Limited | Yes |
| **FIM** | Built-in | Auditbeat | Add-on |
| **Vulnerability Detection** | Built-in | Manual | Add-on |
| **Learning Curve** | Moderate | Steep | Moderate |

### Wazuh Advantages for Home Labs

1. **All-in-One Solution**: Combines SIEM, XDR, and compliance in one platform
2. **No Licensing Costs**: Fully open-source with enterprise features
3. **Easy Deployment**: Single-node or distributed architecture
4. **Active Community**: Extensive documentation and community support
5. **Enterprise Ready**: Skills transfer directly to production environments
6. **Native MITRE ATT&CK**: Built-in technique mapping and detection

---

## Security Considerations

### Production-Like Security Measures

1. **Encrypted Communications**
   - All agent-to-manager traffic uses TLS 1.2+
   - Dashboard uses HTTPS with valid certificates

2. **Authentication**
   - Dashboard requires authentication
   - API uses token-based authentication
   - Agent enrollment requires authorization

3. **Network Segmentation**
   - Wazuh server on dedicated management network
   - Endpoints on separate VLAN
   - Attack box isolated from production

4. **Access Control**
   - Role-based access control (RBAC) in dashboard
   - Principle of least privilege for agents
   - Audit logging of administrative actions

### Lab vs. Production Differences

| Aspect | This Lab | Production |
|--------|----------|------------|
| High Availability | Single node | Clustered |
| Certificate | Self-signed OK | Trusted CA |
| Network | Flat network OK | Segmented |
| Backup | Manual | Automated |
| Retention | 30 days | Compliance-based |

---

## Next Steps

1. **[Set up Wazuh Server](../setup/wazuh-setup.md)** - Install and configure the SIEM
2. **[Configure Windows Agent](../setup/windows-agent-setup.md)** - Deploy endpoint monitoring
3. **[Configure Linux Agent](../setup/linux-agent-setup.md)** - Add Linux monitoring
4. **[Import Detection Rules](../detections/)** - Enable threat detection
5. **[Run Attack Simulations](../simulations/attack_simulations.md)** - Test your detections

---

## Architecture Diagram

> **Note:** Create a visual diagram using draw.io, Lucidchart, or similar tool and save as `diagram.png` in this folder.

**Suggested diagram elements:**
- Wazuh server with three components
- Windows endpoint with Sysmon and agent
- Linux endpoint with auditd and agent
- Network connections with port numbers
- Data flow arrows
- MITRE ATT&CK coverage indicator
