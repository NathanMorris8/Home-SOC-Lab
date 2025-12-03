#!/bin/bash
#
# ============================================================================
# SYSLOG FORWARDER CONFIGURATION SCRIPT
# ============================================================================
#
# This script configures rsyslog to forward logs to the Wazuh agent
# and ensures proper log collection for security monitoring.
#
# Author: Home SOC Lab
# Version: 1.0
# Tested on: Ubuntu 22.04, Debian 11
#
# Usage: sudo ./syslog-forwarder.sh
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

print_header "Syslog Forwarder Configuration"

# Check for root
check_root
print_status "SUCCESS" "Running as root"

# ============================================================================
# 1. INSTALL RSYSLOG (if not present)
# ============================================================================

print_header "Installing rsyslog"

if command -v rsyslogd &> /dev/null; then
    print_status "INFO" "rsyslog is already installed"
else
    print_status "INFO" "Installing rsyslog..."
    apt-get update
    apt-get install -y rsyslog
    print_status "SUCCESS" "rsyslog installed"
fi

# ============================================================================
# 2. CONFIGURE RSYSLOG
# ============================================================================

print_header "Configuring rsyslog"

# Backup existing config
backup_file "/etc/rsyslog.conf"

# Create enhanced rsyslog configuration
cat > /etc/rsyslog.d/50-wazuh.conf << 'EOF'
# ============================================================================
# WAZUH SYSLOG CONFIGURATION
# ============================================================================
# This configuration ensures comprehensive logging for security monitoring

# Include all important facilities
*.info;mail.none;authpriv.none;cron.none    /var/log/messages
authpriv.*                                   /var/log/secure
mail.*                                       -/var/log/maillog
cron.*                                       /var/log/cron
*.emerg                                      :omusrmsg:*
uucp,news.crit                               /var/log/spooler
local7.*                                     /var/log/boot.log

# High precision timestamps
$ActionFileDefaultTemplate RSYSLOG_TraditionalFileFormat

# Rate limiting (prevent log flooding)
$SystemLogRateLimitInterval 1
$SystemLogRateLimitBurst 1000

# ============================================================================
# SECURITY-FOCUSED LOG COLLECTION
# ============================================================================

# Authentication logs (critical for detecting brute force)
auth,authpriv.*                              /var/log/auth.log

# SSH logs
if $programname == 'sshd' then /var/log/ssh.log
& stop

# Sudo logs
if $programname == 'sudo' then /var/log/sudo.log
& stop

# Kernel logs (critical for rootkit detection)
kern.*                                       /var/log/kern.log

# ============================================================================
# LOG RETENTION
# ============================================================================

# Ensure logs are written immediately (for real-time monitoring)
$ActionFileEnableSync on
EOF

print_status "SUCCESS" "Created /etc/rsyslog.d/50-wazuh.conf"

# ============================================================================
# 3. CONFIGURE LOG ROTATION
# ============================================================================

print_header "Configuring log rotation"

cat > /etc/logrotate.d/wazuh-syslog << 'EOF'
# Log rotation for security logs
/var/log/auth.log
/var/log/secure
/var/log/ssh.log
/var/log/sudo.log
/var/log/kern.log
/var/log/messages
{
    rotate 30
    daily
    missingok
    notifempty
    compress
    delaycompress
    sharedscripts
    postrotate
        /usr/bin/killall -HUP rsyslogd 2>/dev/null || true
    endscript
}
EOF

print_status "SUCCESS" "Created /etc/logrotate.d/wazuh-syslog"

# ============================================================================
# 4. ENSURE LOG FILES EXIST WITH CORRECT PERMISSIONS
# ============================================================================

print_header "Setting up log files"

log_files=(
    "/var/log/auth.log"
    "/var/log/secure"
    "/var/log/ssh.log"
    "/var/log/sudo.log"
    "/var/log/kern.log"
    "/var/log/messages"
    "/var/log/syslog"
)

for log_file in "${log_files[@]}"; do
    if [[ ! -f "$log_file" ]]; then
        touch "$log_file"
        print_status "INFO" "Created $log_file"
    fi
    chmod 640 "$log_file"
    chown syslog:adm "$log_file" 2>/dev/null || chown root:adm "$log_file"
done

print_status "SUCCESS" "Log files configured with correct permissions"

# ============================================================================
# 5. RESTART RSYSLOG
# ============================================================================

print_header "Restarting rsyslog"

systemctl restart rsyslog
systemctl enable rsyslog

if systemctl is-active --quiet rsyslog; then
    print_status "SUCCESS" "rsyslog is running"
else
    print_status "ERROR" "rsyslog failed to start"
    exit 1
fi

# ============================================================================
# 6. TEST LOGGING
# ============================================================================

print_header "Testing logging"

# Generate test log entry
logger -p auth.info "Syslog forwarder test - $(date)"

sleep 2

# Verify log was written
if grep -q "Syslog forwarder test" /var/log/auth.log 2>/dev/null || \
   grep -q "Syslog forwarder test" /var/log/syslog 2>/dev/null; then
    print_status "SUCCESS" "Test log entry written successfully"
else
    print_status "WARN" "Could not verify test log entry"
fi

# ============================================================================
# 7. DISPLAY WAZUH AGENT CONFIGURATION
# ============================================================================

print_header "Wazuh Agent Configuration"

echo -e "${CYAN}Add the following to your Wazuh agent ossec.conf:${NC}"
echo ""
cat << 'EOF'
<!-- Syslog Collection -->
<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/auth.log</location>
</localfile>

<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/syslog</location>
</localfile>

<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/secure</location>
</localfile>

<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/messages</location>
</localfile>

<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/kern.log</location>
</localfile>

<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/ssh.log</location>
</localfile>

<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/sudo.log</location>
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
Syslog forwarding has been configured:

  ${GREEN}✓${NC} rsyslog installed and configured
  ${GREEN}✓${NC} Security-focused log collection enabled
  ${GREEN}✓${NC} Log rotation configured (30 days retention)
  ${GREEN}✓${NC} Log file permissions set

Log files created:
  - /var/log/auth.log     (authentication)
  - /var/log/syslog       (system messages)
  - /var/log/secure       (security events)
  - /var/log/kern.log     (kernel messages)
  - /var/log/ssh.log      (SSH activity)
  - /var/log/sudo.log     (sudo usage)

Next steps:
  1. Configure Wazuh agent with the provided ossec.conf entries
  2. Restart Wazuh agent: sudo systemctl restart wazuh-agent
  3. Run auditd configuration: sudo ./auditd-rules.sh
"

print_status "SUCCESS" "Syslog forwarder configuration complete!"

