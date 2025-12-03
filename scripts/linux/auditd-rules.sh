#!/bin/bash
#
# ============================================================================
# AUDITD SECURITY RULES CONFIGURATION SCRIPT
# ============================================================================
#
# This script installs and configures auditd with security-focused rules
# for comprehensive system call monitoring and intrusion detection.
#
# Author: Home SOC Lab
# Version: 1.0
# Tested on: Ubuntu 22.04, Debian 11, CentOS 8/9
#
# MITRE ATT&CK Coverage:
# - T1078 (Valid Accounts)
# - T1136 (Create Account)
# - T1543 (Create/Modify System Process)
# - T1547 (Boot or Logon Autostart)
# - T1548 (Abuse Elevation Control Mechanism)
# - T1562 (Impair Defenses)
#
# Usage: sudo ./auditd-rules.sh
#
# ============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ============================================================================
# FUNCTIONS
# ============================================================================

print_status() {
    local status=$1
    local message=$2
    
    case $status in
        "INFO")
            echo -e "${YELLOW}[*]${NC} $message"
            ;;
        "SUCCESS")
            echo -e "${GREEN}[+]${NC} $message"
            ;;
        "ERROR")
            echo -e "${RED}[!]${NC} $message"
            ;;
        "WARN")
            echo -e "${YELLOW}[!]${NC} $message"
            ;;
    esac
}

print_header() {
    echo -e "${CYAN}"
    echo "========================================"
    echo "  $1"
    echo "========================================"
    echo -e "${NC}"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        print_status "ERROR" "This script must be run as root"
        echo "Usage: sudo $0"
        exit 1
    fi
}

detect_os() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS=$ID
    else
        print_status "ERROR" "Cannot detect OS"
        exit 1
    fi
}

backup_file() {
    local file=$1
    if [[ -f "$file" ]]; then
        cp "$file" "${file}.bak.$(date +%Y%m%d_%H%M%S)"
        print_status "INFO" "Backed up $file"
    fi
}

# ============================================================================
# MAIN SCRIPT
# ============================================================================

print_header "Auditd Security Rules Configuration"

# Check for root
check_root
print_status "SUCCESS" "Running as root"

# Detect OS
detect_os
print_status "INFO" "Detected OS: $OS"

# ============================================================================
# 1. INSTALL AUDITD
# ============================================================================

print_header "Installing auditd"

case $OS in
    ubuntu|debian)
        if ! command -v auditd &> /dev/null; then
            apt-get update
            apt-get install -y auditd audispd-plugins
            print_status "SUCCESS" "auditd installed"
        else
            print_status "INFO" "auditd is already installed"
        fi
        ;;
    centos|rhel|fedora|rocky|almalinux)
        if ! command -v auditd &> /dev/null; then
            yum install -y audit audit-libs
            print_status "SUCCESS" "auditd installed"
        else
            print_status "INFO" "auditd is already installed"
        fi
        ;;
    *)
        print_status "WARN" "Unsupported OS: $OS - attempting generic install"
        apt-get install -y auditd audispd-plugins 2>/dev/null || \
        yum install -y audit audit-libs 2>/dev/null || \
        { print_status "ERROR" "Could not install auditd"; exit 1; }
        ;;
esac

# ============================================================================
# 2. CREATE SECURITY AUDIT RULES
# ============================================================================

print_header "Creating security audit rules"

# Backup existing rules
backup_file "/etc/audit/rules.d/audit.rules"

# Create comprehensive security rules
cat > /etc/audit/rules.d/security.rules << 'EOF'
# ============================================================================
# WAZUH SECURITY AUDIT RULES
# ============================================================================
#
# These rules are designed for security monitoring and intrusion detection.
# They are mapped to MITRE ATT&CK framework where applicable.
#
# Author: Home SOC Lab
# ============================================================================

# First rule - delete all existing rules
-D

# Set buffer size (increase for busy systems)
-b 8192

# Set failure mode (1=printk, 2=panic)
-f 1

# ============================================================================
# SELF-AUDITING
# Protect the audit system itself
# ============================================================================

-w /var/log/audit/ -p wa -k audit_logs
-w /etc/audit/ -p wa -k audit_config
-w /etc/audisp/ -p wa -k audit_config
-w /sbin/auditctl -p x -k audit_tools
-w /sbin/auditd -p x -k audit_tools
-w /usr/sbin/auditd -p x -k audit_tools

# ============================================================================
# AUTHENTICATION AND AUTHORIZATION
# MITRE: T1078 (Valid Accounts), T1136 (Create Account)
# ============================================================================

# Monitor authentication files
-w /etc/passwd -p wa -k identity
-w /etc/group -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/gshadow -p wa -k identity
-w /etc/security/opasswd -p wa -k identity

# Monitor login files
-w /var/log/lastlog -p wa -k logins
-w /var/run/faillock -p wa -k logins
-w /var/log/tallylog -p wa -k logins
-w /var/log/faillog -p wa -k logins

# Monitor sudo and su
-w /etc/sudoers -p wa -k sudoers
-w /etc/sudoers.d -p wa -k sudoers
-w /usr/bin/sudo -p x -k sudo_exec
-w /usr/bin/su -p x -k su_exec

# PAM configuration
-w /etc/pam.d -p wa -k pam_config
-w /etc/security -p wa -k pam_config

# SSH configuration
-w /etc/ssh/sshd_config -p wa -k sshd_config
-w /etc/ssh/ssh_config -p wa -k ssh_config
-w ~/.ssh -p wa -k ssh_keys

# ============================================================================
# PERSISTENCE MECHANISMS
# MITRE: T1547 (Boot/Logon Autostart), T1543 (System Process)
# ============================================================================

# Cron jobs
-w /etc/crontab -p wa -k cron
-w /etc/cron.d -p wa -k cron
-w /etc/cron.daily -p wa -k cron
-w /etc/cron.weekly -p wa -k cron
-w /etc/cron.monthly -p wa -k cron
-w /etc/cron.hourly -p wa -k cron
-w /var/spool/cron -p wa -k cron
-w /var/spool/cron/crontabs -p wa -k cron

# Systemd services
-w /etc/systemd/system -p wa -k systemd
-w /usr/lib/systemd/system -p wa -k systemd
-w /lib/systemd/system -p wa -k systemd

# Init scripts
-w /etc/init.d -p wa -k init
-w /etc/init -p wa -k init
-w /etc/rc.d -p wa -k init
-w /etc/rc.local -p wa -k init

# Profile scripts (shell startup)
-w /etc/profile -p wa -k profile
-w /etc/profile.d -p wa -k profile
-w /etc/bash.bashrc -p wa -k profile
-w /etc/bashrc -p wa -k profile
-w /etc/zsh -p wa -k profile

# ============================================================================
# PRIVILEGE ESCALATION
# MITRE: T1548 (Abuse Elevation Control Mechanism)
# ============================================================================

# Monitor setuid/setgid changes (32-bit)
-a always,exit -F arch=b32 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod

# Monitor setuid/setgid changes (64-bit)
-a always,exit -F arch=b64 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b64 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod

# Privilege escalation syscalls (32-bit)
-a always,exit -F arch=b32 -S setuid -S setgid -S setreuid -S setregid -S setresuid -S setresgid -k privilege_escalation

# Privilege escalation syscalls (64-bit)
-a always,exit -F arch=b64 -S setuid -S setgid -S setreuid -S setregid -S setresuid -S setresgid -k privilege_escalation

# Monitor execve as root from non-root user (32-bit)
-a always,exit -F arch=b32 -S execve -C uid!=euid -F euid=0 -k privilege_escalation

# Monitor execve as root from non-root user (64-bit)
-a always,exit -F arch=b64 -S execve -C uid!=euid -F euid=0 -k privilege_escalation

# ============================================================================
# NETWORK CONFIGURATION
# MITRE: T1071 (Application Layer Protocol)
# ============================================================================

-w /etc/hosts -p wa -k network_config
-w /etc/hosts.allow -p wa -k network_config
-w /etc/hosts.deny -p wa -k network_config
-w /etc/sysconfig/network -p wa -k network_config
-w /etc/network -p wa -k network_config
-w /etc/netplan -p wa -k network_config
-w /etc/resolv.conf -p wa -k network_config
-w /etc/nsswitch.conf -p wa -k network_config

# Monitor iptables/nftables changes
-w /etc/iptables -p wa -k firewall
-w /etc/nftables -p wa -k firewall
-w /sbin/iptables -p x -k firewall
-w /sbin/ip6tables -p x -k firewall
-w /sbin/nft -p x -k firewall

# ============================================================================
# SUSPICIOUS TOOL EXECUTION
# ============================================================================

# Network reconnaissance tools
-w /usr/bin/wget -p x -k suspicious_tools
-w /usr/bin/curl -p x -k suspicious_tools
-w /usr/bin/nc -p x -k suspicious_tools
-w /usr/bin/ncat -p x -k suspicious_tools
-w /usr/bin/netcat -p x -k suspicious_tools
-w /usr/bin/nmap -p x -k suspicious_tools
-w /usr/bin/tcpdump -p x -k suspicious_tools
-w /usr/sbin/tcpdump -p x -k suspicious_tools
-w /usr/bin/wireshark -p x -k suspicious_tools

# Compilers (could indicate malware compilation)
-w /usr/bin/gcc -p x -k compilers
-w /usr/bin/g++ -p x -k compilers
-w /usr/bin/make -p x -k compilers

# Package managers (detect software installation)
-w /usr/bin/apt -p x -k package_managers
-w /usr/bin/apt-get -p x -k package_managers
-w /usr/bin/dpkg -p x -k package_managers
-w /usr/bin/yum -p x -k package_managers
-w /usr/bin/rpm -p x -k package_managers
-w /usr/bin/dnf -p x -k package_managers

# Remote access tools
-w /usr/bin/ssh -p x -k remote_access
-w /usr/bin/scp -p x -k remote_access
-w /usr/bin/sftp -p x -k remote_access
-w /usr/bin/rsync -p x -k remote_access

# ============================================================================
# KERNEL AND MODULES
# MITRE: T1547.006 (Kernel Modules)
# ============================================================================

-w /sbin/insmod -p x -k kernel_modules
-w /sbin/rmmod -p x -k kernel_modules
-w /sbin/modprobe -p x -k kernel_modules
-w /usr/sbin/insmod -p x -k kernel_modules
-w /usr/sbin/rmmod -p x -k kernel_modules
-w /usr/sbin/modprobe -p x -k kernel_modules

# Module load/unload syscalls (32-bit)
-a always,exit -F arch=b32 -S init_module -S delete_module -S finit_module -k kernel_modules

# Module load/unload syscalls (64-bit)
-a always,exit -F arch=b64 -S init_module -S delete_module -S finit_module -k kernel_modules

# Monitor kernel parameters
-w /etc/sysctl.conf -p wa -k sysctl
-w /etc/sysctl.d -p wa -k sysctl

# ============================================================================
# BINARY DIRECTORIES
# Detect unauthorized binary modifications
# ============================================================================

-w /usr/bin -p wa -k binaries
-w /usr/sbin -p wa -k binaries
-w /bin -p wa -k binaries
-w /sbin -p wa -k binaries
-w /usr/local/bin -p wa -k binaries
-w /usr/local/sbin -p wa -k binaries

# Library directories
-w /lib -p wa -k libraries
-w /lib64 -p wa -k libraries
-w /usr/lib -p wa -k libraries
-w /usr/lib64 -p wa -k libraries

# ============================================================================
# DATA EXFILTRATION INDICATORS
# ============================================================================

# Compression tools
-w /usr/bin/zip -p x -k data_archive
-w /usr/bin/gzip -p x -k data_archive
-w /usr/bin/tar -p x -k data_archive
-w /usr/bin/bzip2 -p x -k data_archive
-w /usr/bin/xz -p x -k data_archive
-w /usr/bin/7z -p x -k data_archive

# ============================================================================
# MAKE CONFIGURATION IMMUTABLE (OPTIONAL)
# Uncomment for production - prevents rule changes until reboot
# ============================================================================
# -e 2
EOF

print_status "SUCCESS" "Created /etc/audit/rules.d/security.rules"

# ============================================================================
# 3. CONFIGURE AUDITD
# ============================================================================

print_header "Configuring auditd"

backup_file "/etc/audit/auditd.conf"

# Modify auditd.conf for better performance
if [ -f /etc/audit/auditd.conf ]; then
    # Increase log file size
    sed -i 's/^max_log_file =.*/max_log_file = 50/' /etc/audit/auditd.conf
    
    # Set number of logs to keep
    sed -i 's/^num_logs =.*/num_logs = 10/' /etc/audit/auditd.conf
    
    # Set action when disk space is low
    sed -i 's/^space_left_action =.*/space_left_action = SYSLOG/' /etc/audit/auditd.conf
    
    print_status "SUCCESS" "auditd.conf configured"
fi

# ============================================================================
# 4. RESTART AUDITD
# ============================================================================

print_header "Restarting auditd"

# Load new rules
augenrules --load 2>/dev/null || auditctl -R /etc/audit/rules.d/security.rules

# Restart service
systemctl restart auditd
systemctl enable auditd

if systemctl is-active --quiet auditd; then
    print_status "SUCCESS" "auditd is running"
else
    print_status "ERROR" "auditd failed to start"
    exit 1
fi

# ============================================================================
# 5. VERIFY RULES
# ============================================================================

print_header "Verifying audit rules"

rule_count=$(auditctl -l | wc -l)
print_status "INFO" "Loaded $rule_count audit rules"

# Show sample rules
echo ""
echo "Sample loaded rules:"
auditctl -l | head -10
echo "..."

# ============================================================================
# 6. TEST LOGGING
# ============================================================================

print_header "Testing audit logging"

# Generate a test event
touch /tmp/audit_test_file
rm /tmp/audit_test_file

sleep 2

# Check for recent audit events
recent_events=$(ausearch -ts recent 2>/dev/null | head -5)
if [ -n "$recent_events" ]; then
    print_status "SUCCESS" "Audit events are being captured"
else
    print_status "WARN" "Could not verify audit events"
fi

# ============================================================================
# 7. DISPLAY WAZUH CONFIGURATION
# ============================================================================

print_header "Wazuh Agent Configuration"

echo -e "${CYAN}Add the following to your Wazuh agent ossec.conf:${NC}"
echo ""
cat << 'EOF'
<!-- Audit Log Collection -->
<localfile>
  <log_format>audit</log_format>
  <location>/var/log/audit/audit.log</location>
</localfile>
EOF

echo ""
print_status "INFO" "Restart Wazuh agent after updating ossec.conf:"
echo "    sudo systemctl restart wazuh-agent"

# ============================================================================
# SUMMARY
# ============================================================================

print_header "Configuration Complete"

echo -e "
Auditd security rules have been configured:

  ${GREEN}✓${NC} auditd installed and running
  ${GREEN}✓${NC} Security audit rules loaded ($rule_count rules)
  ${GREEN}✓${NC} Log retention configured
  ${GREEN}✓${NC} MITRE ATT&CK coverage enabled

Key audit categories:
  - identity       (user/group changes)
  - logins         (authentication events)
  - sudoers        (privilege configuration)
  - cron           (scheduled tasks)
  - systemd        (service persistence)
  - privilege_escalation  (setuid/setgid abuse)
  - kernel_modules (rootkit detection)
  - suspicious_tools     (recon/attack tools)

Useful commands:
  View rules:       sudo auditctl -l
  Search logs:      sudo ausearch -k identity
  Generate report:  sudo aureport
  Check status:     sudo systemctl status auditd

Next steps:
  1. Add audit log to Wazuh agent configuration
  2. Restart Wazuh agent
  3. Verify events appear in Wazuh dashboard
"

print_status "SUCCESS" "Auditd configuration complete!"

