# 🐧 Linux Agent Setup Guide

This guide covers installing the Wazuh agent on Ubuntu/Debian Linux, configuring auditd for system call monitoring, and setting up comprehensive log collection.

---

## 📋 Table of Contents

- [Prerequisites](#prerequisites)
- [Part 1: Install Wazuh Agent](#part-1-install-wazuh-agent)
- [Part 2: Configure Auditd](#part-2-configure-auditd)
- [Part 3: Configure Log Collection](#part-3-configure-log-collection)
- [Part 4: File Integrity Monitoring](#part-4-file-integrity-monitoring)
- [Verify Log Collection](#verify-log-collection)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before starting, ensure you have:

- [ ] Ubuntu 22.04 LTS or Debian 11+ (or compatible distribution)
- [ ] Root or sudo access
- [ ] Wazuh server IP address
- [ ] Network connectivity to Wazuh server (port 1514/1515)

### Verify Network Connectivity

```bash
# Test connection to Wazuh server
nc -zv 192.168.1.100 1514
nc -zv 192.168.1.100 1515

# If nc not available
curl -v telnet://192.168.1.100:1514
```

---

## Part 1: Install Wazuh Agent

### Method 1: Package Manager Installation (Recommended)

#### Step 1: Add Wazuh Repository

```bash
# Install prerequisites
sudo apt update
sudo apt install -y curl apt-transport-https lsb-release gnupg2

# Import GPG key
curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | sudo gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import && sudo chmod 644 /usr/share/keyrings/wazuh.gpg

# Add repository
echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" | sudo tee -a /etc/apt/sources.list.d/wazuh.list

# Update package list
sudo apt update
```

#### Step 2: Install Agent

```bash
# Set your Wazuh manager IP
WAZUH_MANAGER="192.168.1.100"

# Install agent with configuration
sudo WAZUH_MANAGER="$WAZUH_MANAGER" apt install -y wazuh-agent
```

#### Step 3: Configure Agent

Edit `/var/ossec/etc/ossec.conf` if needed:

```bash
sudo nano /var/ossec/etc/ossec.conf
```

Verify the manager address:

```xml
<client>
  <server>
    <address>192.168.1.100</address>
    <port>1514</port>
    <protocol>tcp</protocol>
  </server>
</client>
```

#### Step 4: Start Agent

```bash
# Reload systemd
sudo systemctl daemon-reload

# Enable and start agent
sudo systemctl enable wazuh-agent
sudo systemctl start wazuh-agent

# Verify status
sudo systemctl status wazuh-agent
```

### Method 2: Automated Script Installation

Save as `install-wazuh-agent.sh`:

```bash
#!/bin/bash
#
# Wazuh Agent Installation Script for Linux
# Usage: sudo ./install-wazuh-agent.sh <MANAGER_IP> [AGENT_NAME]
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}[!] This script must be run as root${NC}"
   exit 1
fi

# Check arguments
if [[ -z "$1" ]]; then
    echo -e "${RED}[!] Usage: $0 <MANAGER_IP> [AGENT_NAME]${NC}"
    exit 1
fi

WAZUH_MANAGER="$1"
WAZUH_AGENT_NAME="${2:-$(hostname)}"

echo -e "${YELLOW}[*] Installing Wazuh Agent...${NC}"
echo -e "${YELLOW}[*] Manager: $WAZUH_MANAGER${NC}"
echo -e "${YELLOW}[*] Agent Name: $WAZUH_AGENT_NAME${NC}"

# Detect OS
if [ -f /etc/debian_version ]; then
    OS="debian"
elif [ -f /etc/redhat-release ]; then
    OS="redhat"
else
    echo -e "${RED}[!] Unsupported OS${NC}"
    exit 1
fi

echo -e "${YELLOW}[*] Detected OS: $OS${NC}"

if [ "$OS" == "debian" ]; then
    # Install prerequisites
    apt update
    apt install -y curl apt-transport-https lsb-release gnupg2

    # Import GPG key
    curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import && chmod 644 /usr/share/keyrings/wazuh.gpg

    # Add repository
    echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" | tee -a /etc/apt/sources.list.d/wazuh.list

    # Install agent
    apt update
    WAZUH_MANAGER="$WAZUH_MANAGER" WAZUH_AGENT_NAME="$WAZUH_AGENT_NAME" apt install -y wazuh-agent
    
elif [ "$OS" == "redhat" ]; then
    # Import GPG key
    rpm --import https://packages.wazuh.com/key/GPG-KEY-WAZUH

    # Add repository
    cat > /etc/yum.repos.d/wazuh.repo << EOF
[wazuh]
gpgcheck=1
gpgkey=https://packages.wazuh.com/key/GPG-KEY-WAZUH
enabled=1
name=EL-\$releasever - Wazuh
baseurl=https://packages.wazuh.com/4.x/yum/
protect=1
EOF

    # Install agent
    WAZUH_MANAGER="$WAZUH_MANAGER" WAZUH_AGENT_NAME="$WAZUH_AGENT_NAME" yum install -y wazuh-agent
fi

# Enable and start service
systemctl daemon-reload
systemctl enable wazuh-agent
systemctl start wazuh-agent

# Verify
if systemctl is-active --quiet wazuh-agent; then
    echo -e "${GREEN}[+] Wazuh Agent installed and running!${NC}"
    echo -e "${GREEN}[+] Agent Name: $WAZUH_AGENT_NAME${NC}"
    echo -e "${GREEN}[+] Manager: $WAZUH_MANAGER${NC}"
else
    echo -e "${RED}[!] Agent installation may have failed. Check logs.${NC}"
    exit 1
fi
```

Run it:
```bash
chmod +x install-wazuh-agent.sh
sudo ./install-wazuh-agent.sh 192.168.1.100 MyLinuxServer
```

---

## Part 2: Configure Auditd

The Linux Audit System (auditd) provides detailed system call logging for security monitoring.

### Step 1: Install Auditd

```bash
# Ubuntu/Debian
sudo apt install -y auditd audispd-plugins

# RHEL/CentOS
sudo yum install -y audit audit-libs
```

### Step 2: Configure Audit Rules

Create security-focused audit rules:

```bash
# Backup existing rules
sudo cp /etc/audit/rules.d/audit.rules /etc/audit/rules.d/audit.rules.bak

# Create new rules file
sudo tee /etc/audit/rules.d/security.rules << 'EOF'
# Wazuh Security Audit Rules
# First rule - delete all existing rules
-D

# Buffer Size
-b 8192

# Failure Mode (1=print, 2=panic)
-f 1

# ============================================
# AUTHENTICATION & AUTHORIZATION
# ============================================

# Monitor login/logout events
-w /var/log/lastlog -p wa -k logins
-w /var/log/tallylog -p wa -k logins
-w /var/run/faillock -p wa -k logins

# Monitor authentication files
-w /etc/passwd -p wa -k identity
-w /etc/group -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/gshadow -p wa -k identity
-w /etc/security/opasswd -p wa -k identity

# Monitor sudo/su usage
-w /etc/sudoers -p wa -k sudoers
-w /etc/sudoers.d -p wa -k sudoers

# Monitor PAM configuration
-w /etc/pam.d -p wa -k pam

# ============================================
# PERSISTENCE
# ============================================

# Monitor cron
-w /etc/crontab -p wa -k cron
-w /etc/cron.d -p wa -k cron
-w /etc/cron.daily -p wa -k cron
-w /etc/cron.weekly -p wa -k cron
-w /etc/cron.monthly -p wa -k cron
-w /var/spool/cron/crontabs -p wa -k cron

# Monitor systemd services
-w /etc/systemd/system -p wa -k systemd
-w /usr/lib/systemd/system -p wa -k systemd

# Monitor init scripts
-w /etc/init.d -p wa -k init
-w /etc/rc.d -p wa -k init

# ============================================
# PRIVILEGE ESCALATION
# ============================================

# Monitor setuid/setgid
-a always,exit -F arch=b64 -S setuid -S setgid -S setreuid -S setregid -k privilege_escalation
-a always,exit -F arch=b32 -S setuid -S setgid -S setreuid -S setregid -k privilege_escalation

# Monitor privilege changes
-a always,exit -F arch=b64 -S execve -C uid!=euid -F euid=0 -k privilege_escalation
-a always,exit -F arch=b32 -S execve -C uid!=euid -F euid=0 -k privilege_escalation

# ============================================
# COMMAND EXECUTION
# ============================================

# Monitor common shells
-w /bin/bash -p x -k shell_exec
-w /bin/sh -p x -k shell_exec
-w /bin/zsh -p x -k shell_exec
-w /usr/bin/bash -p x -k shell_exec

# Monitor admin tools
-w /usr/bin/wget -p x -k suspicious_tools
-w /usr/bin/curl -p x -k suspicious_tools
-w /usr/bin/nc -p x -k suspicious_tools
-w /usr/bin/ncat -p x -k suspicious_tools
-w /usr/bin/nmap -p x -k suspicious_tools
-w /usr/bin/rawshark -p x -k suspicious_tools
-w /usr/bin/tcpdump -p x -k suspicious_tools

# ============================================
# NETWORK CONFIGURATION
# ============================================

# Monitor network config files
-w /etc/hosts -p wa -k network_config
-w /etc/network -p wa -k network_config
-w /etc/sysconfig/network -p wa -k network_config
-w /etc/resolv.conf -p wa -k network_config

# Monitor SSH configuration
-w /etc/ssh/sshd_config -p wa -k sshd_config
-w /etc/ssh/ssh_config -p wa -k ssh_config

# ============================================
# FILE SYSTEM CHANGES
# ============================================

# Monitor binary directories
-w /usr/bin -p wa -k binaries
-w /usr/sbin -p wa -k binaries
-w /bin -p wa -k binaries
-w /sbin -p wa -k binaries

# Monitor library directories
-w /lib -p wa -k libraries
-w /lib64 -p wa -k libraries
-w /usr/lib -p wa -k libraries

# ============================================
# KERNEL & MODULES
# ============================================

# Monitor kernel modules
-w /sbin/insmod -p x -k kernel_modules
-w /sbin/rmmod -p x -k kernel_modules
-w /sbin/modprobe -p x -k kernel_modules
-a always,exit -F arch=b64 -S init_module -S delete_module -k kernel_modules
-a always,exit -F arch=b32 -S init_module -S delete_module -k kernel_modules

# ============================================
# DATA EXFILTRATION
# ============================================

# Monitor data access tools
-w /usr/bin/zip -p x -k data_archive
-w /usr/bin/gzip -p x -k data_archive
-w /usr/bin/tar -p x -k data_archive

# Make configuration immutable (uncomment for production)
# -e 2
EOF
```

### Step 3: Enable and Restart Auditd

```bash
# Enable auditd
sudo systemctl enable auditd

# Restart to apply rules
sudo systemctl restart auditd

# Verify rules loaded
sudo auditctl -l
```

### Step 4: Verify Audit Logging

```bash
# Generate a test event
sudo cat /etc/shadow > /dev/null

# Check audit log
sudo ausearch -k identity --raw | tail -5

# Search for recent events
sudo ausearch -ts recent
```

---

## Part 3: Configure Log Collection

Configure the Wazuh agent to collect relevant Linux logs.

### Edit Agent Configuration

```bash
sudo nano /var/ossec/etc/ossec.conf
```

Add log collection settings within `<ossec_config>`:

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
    </enrollment>
  </client>

  <!-- ============================================ -->
  <!-- LOG COLLECTION -->
  <!-- ============================================ -->

  <!-- Authentication logs -->
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/auth.log</location>
  </localfile>

  <!-- System logs -->
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/syslog</location>
  </localfile>

  <!-- Secure/Messages log (RHEL/CentOS) -->
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/secure</location>
  </localfile>

  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/messages</location>
  </localfile>

  <!-- Audit logs -->
  <localfile>
    <log_format>audit</log_format>
    <location>/var/log/audit/audit.log</location>
  </localfile>

  <!-- dpkg/apt logs -->
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/dpkg.log</location>
  </localfile>

  <!-- Kernel logs -->
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/kern.log</location>
  </localfile>

  <!-- Apache logs (if installed) -->
  <localfile>
    <log_format>apache</log_format>
    <location>/var/log/apache2/access.log</location>
  </localfile>

  <localfile>
    <log_format>apache</log_format>
    <location>/var/log/apache2/error.log</location>
  </localfile>

  <!-- Nginx logs (if installed) -->
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/nginx/access.log</location>
  </localfile>

  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/nginx/error.log</location>
  </localfile>

  <!-- SSH logs -->
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/auth.log</location>
  </localfile>

  <!-- ============================================ -->
  <!-- FILE INTEGRITY MONITORING -->
  <!-- ============================================ -->
  
  <syscheck>
    <disabled>no</disabled>
    <frequency>300</frequency>
    <scan_on_start>yes</scan_on_start>
    
    <!-- Critical system directories -->
    <directories check_all="yes" realtime="yes">/etc</directories>
    <directories check_all="yes" realtime="yes">/bin</directories>
    <directories check_all="yes" realtime="yes">/sbin</directories>
    <directories check_all="yes" realtime="yes">/usr/bin</directories>
    <directories check_all="yes" realtime="yes">/usr/sbin</directories>
    
    <!-- Ignore frequently changing files -->
    <ignore>/etc/mtab</ignore>
    <ignore>/etc/resolv.conf</ignore>
    <ignore>/etc/adjtime</ignore>
    <ignore>/etc/ld.so.cache</ignore>
    
    <!-- Ignore log directories -->
    <ignore type="sregex">.log$</ignore>
  </syscheck>

  <!-- ============================================ -->
  <!-- ROOTCHECK -->
  <!-- ============================================ -->
  
  <rootcheck>
    <disabled>no</disabled>
    <check_files>yes</check_files>
    <check_trojans>yes</check_trojans>
    <check_dev>yes</check_dev>
    <check_sys>yes</check_sys>
    <check_pids>yes</check_pids>
    <check_ports>yes</check_ports>
    <check_if>yes</check_if>
    <frequency>36000</frequency>
    <rootkit_files>/var/ossec/etc/shared/rootkit_files.txt</rootkit_files>
    <rootkit_trojans>/var/ossec/etc/shared/rootkit_trojans.txt</rootkit_trojans>
  </rootcheck>

  <!-- ============================================ -->
  <!-- ACTIVE RESPONSE -->
  <!-- ============================================ -->
  
  <active-response>
    <disabled>no</disabled>
  </active-response>
</ossec_config>
```

### Restart Agent

```bash
sudo systemctl restart wazuh-agent
sudo systemctl status wazuh-agent
```

---

## Part 4: File Integrity Monitoring

Wazuh's File Integrity Monitoring (FIM) detects changes to critical files.

### FIM Configuration Details

The configuration above includes basic FIM. Here are additional directories to monitor:

```xml
<!-- Add to syscheck section in ossec.conf -->

<!-- Web application directories (adjust paths as needed) -->
<directories check_all="yes">/var/www</directories>

<!-- Home directories (for user configuration changes) -->
<directories check_all="yes">/home/*/.ssh</directories>
<directories check_all="yes">/home/*/.bashrc</directories>
<directories check_all="yes">/home/*/.profile</directories>

<!-- Cron directories -->
<directories check_all="yes" realtime="yes">/etc/cron.d</directories>
<directories check_all="yes" realtime="yes">/etc/cron.daily</directories>
<directories check_all="yes" realtime="yes">/var/spool/cron</directories>

<!-- Startup scripts -->
<directories check_all="yes" realtime="yes">/etc/init.d</directories>
<directories check_all="yes" realtime="yes">/etc/systemd/system</directories>

<!-- Report file changes -->
<alert_new_files>yes</alert_new_files>
```

### Verify FIM is Working

```bash
# Create a test file in monitored directory
sudo touch /etc/test_fim_file

# Wait a moment, then check Wazuh logs
sudo tail -f /var/ossec/logs/ossec.log | grep -i syscheck

# Clean up
sudo rm /etc/test_fim_file
```

---

## Verify Log Collection

### Check Agent Status

```bash
# Verify agent is running
sudo systemctl status wazuh-agent

# Check agent log
sudo tail -f /var/ossec/logs/ossec.log
```

### Check on Wazuh Server

```bash
# SSH to Wazuh server
# List agents
sudo /var/ossec/bin/agent_control -l

# Check specific agent info
sudo /var/ossec/bin/agent_control -i 002  # Replace with agent ID
```

### Generate Test Events

```bash
# Failed SSH login (generates auth event)
ssh invaliduser@localhost

# Successful login attempt
sudo su -

# File change (generates audit event)
sudo touch /etc/hosts

# Package installation
sudo apt install -y htop

# View events in Wazuh Dashboard
```

### Check Wazuh Dashboard

1. Login to Wazuh Dashboard: `https://192.168.1.100`
2. Navigate to **Security Events**
3. Filter by:
   - Agent: Your Linux agent name
   - Rule groups: `syslog`, `authentication`, `syscheck`

---

## Troubleshooting

### Agent Not Connecting

```bash
# Check agent status
sudo /var/ossec/bin/wazuh-control status

# View agent log for errors
sudo tail -50 /var/ossec/logs/ossec.log

# Test connectivity
nc -zv 192.168.1.100 1514

# Restart agent
sudo systemctl restart wazuh-agent
```

### No Events in Dashboard

```bash
# Verify log files exist
ls -la /var/log/auth.log /var/log/syslog

# Check if agent is reading logs
sudo grep "Analyzing" /var/ossec/logs/ossec.log

# Verify ossec.conf syntax
sudo /var/ossec/bin/wazuh-control config-test
```

### Audit Events Not Appearing

```bash
# Check auditd status
sudo systemctl status auditd

# Verify rules are loaded
sudo auditctl -l

# Check audit log permissions
ls -la /var/log/audit/audit.log

# Ensure Wazuh can read audit log
sudo usermod -a -G adm ossec
sudo systemctl restart wazuh-agent
```

### Common Error Messages

| Error | Solution |
|-------|----------|
| `Unable to connect to server` | Check firewall, verify manager IP |
| `Invalid key` | Re-register agent on manager |
| `Permission denied` | Check file permissions, restart agent |
| `Queue full` | Increase queue size in config |

---

## Quick Reference

### Important Paths

| Path | Description |
|------|-------------|
| `/var/ossec/` | Wazuh agent root directory |
| `/var/ossec/etc/ossec.conf` | Agent configuration |
| `/var/ossec/logs/ossec.log` | Agent log file |
| `/etc/audit/rules.d/` | Audit rule files |
| `/var/log/audit/audit.log` | Audit events |
| `/var/log/auth.log` | Authentication log |
| `/var/log/syslog` | System log |

### Service Commands

```bash
# Wazuh Agent
sudo systemctl start wazuh-agent
sudo systemctl stop wazuh-agent
sudo systemctl restart wazuh-agent
sudo systemctl status wazuh-agent

# Auditd
sudo systemctl start auditd
sudo systemctl stop auditd
sudo systemctl restart auditd
sudo auditctl -l   # List rules
sudo aureport      # Generate report
```

### Useful Commands

```bash
# Check agent version
/var/ossec/bin/wazuh-control info

# Test configuration
/var/ossec/bin/wazuh-control config-test

# Re-register agent
/var/ossec/bin/agent-auth -m 192.168.1.100

# Search audit events
ausearch -k identity -ts today
ausearch -m USER_LOGIN -ts recent
```

---

## Next Steps

1. ➡️ **[Import Detection Rules](../detections/)** - Add custom threat detection
2. ➡️ **[Configure Dashboards](../dashboards/wazuh_dashboards.md)** - Create visualizations
3. ➡️ **[Run Attack Simulations](../simulations/attack_simulations.md)** - Test your setup
