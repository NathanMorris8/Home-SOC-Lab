# 🛡️ Wazuh Server Setup Guide

This guide walks you through installing Wazuh 4.x on Ubuntu 22.04 LTS as an all-in-one deployment (Manager, Indexer, and Dashboard on a single server).

---

## 📋 Table of Contents

- [Prerequisites](#prerequisites)
- [System Requirements](#system-requirements)
- [Installation Methods](#installation-methods)
- [Method 1: Quick Install (Recommended)](#method-1-quick-install-recommended)
- [Method 2: Step-by-Step Install](#method-2-step-by-step-install)
- [Post-Installation Configuration](#post-installation-configuration)
- [Verify Installation](#verify-installation)
- [Firewall Configuration](#firewall-configuration)
- [Accessing the Dashboard](#accessing-the-dashboard)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before starting, ensure you have:

- [ ] Ubuntu 22.04 LTS (fresh installation recommended)
- [ ] Root or sudo access
- [ ] Static IP address configured
- [ ] Internet connectivity
- [ ] Hostname configured

### Set Hostname

```bash
# Set a meaningful hostname
sudo hostnamectl set-hostname wazuh-server

# Add to /etc/hosts
echo "127.0.0.1 wazuh-server" | sudo tee -a /etc/hosts

# Verify
hostname
```

### Configure Static IP (if needed)

Edit `/etc/netplan/00-installer-config.yaml`:

```yaml
network:
  version: 2
  ethernets:
    ens33:  # Your interface name
      addresses:
        - 192.168.1.100/24
      gateway4: 192.168.1.1
      nameservers:
        addresses:
          - 8.8.8.8
          - 8.8.4.4
```

Apply changes:
```bash
sudo netplan apply
```

---

## System Requirements

### Minimum Requirements (Lab Environment)

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| CPU | 4 cores | 8 cores |
| RAM | 8 GB | 16 GB |
| Storage | 50 GB | 100 GB SSD |
| Network | 1 Gbps | 1 Gbps |

### Recommended VM Settings

```
# VirtualBox/VMware Settings
CPU: 4 cores (enable VT-x/AMD-V)
RAM: 8192 MB
Disk: 80 GB (dynamically allocated)
Network: Bridged Adapter
```

---

## Installation Methods

Choose one of the following methods:

| Method | Complexity | Best For |
|--------|------------|----------|
| Quick Install | Easy | Beginners, lab environments |
| Step-by-Step | Moderate | Learning, customization |
| Docker | Advanced | Containerized deployments |

---

## Method 1: Quick Install (Recommended)

Wazuh provides an all-in-one installation script that handles everything.

### Step 1: Update System

```bash
# Update package lists and upgrade existing packages
sudo apt update && sudo apt upgrade -y

# Install required dependencies
sudo apt install -y curl apt-transport-https lsb-release gnupg2
```

### Step 2: Download and Run Installer

```bash
# Download the Wazuh installation assistant
curl -sO https://packages.wazuh.com/4.7/wazuh-install.sh

# Make it executable
chmod +x wazuh-install.sh

# Run the installer (this takes 10-20 minutes)
sudo ./wazuh-install.sh -a
```

**What this does:**
- Installs Wazuh Indexer (OpenSearch)
- Installs Wazuh Manager
- Installs Wazuh Dashboard
- Generates SSL certificates
- Configures all components
- Creates admin credentials

### Step 3: Save Credentials

⚠️ **IMPORTANT:** The installer displays credentials at the end. Save them!

```
INFO: --- Summary ---
INFO: You can access the web interface https://<wazuh-dashboard-ip>
    User: admin
    Password: <generated-password>
```

Save these credentials:
```bash
# Store credentials securely
echo "Wazuh Admin Password: <your-password>" >> ~/wazuh-credentials.txt
chmod 600 ~/wazuh-credentials.txt
```

### Step 4: Verify Services

```bash
# Check all Wazuh services are running
sudo systemctl status wazuh-manager
sudo systemctl status wazuh-indexer
sudo systemctl status wazuh-dashboard

# Expected output: "active (running)" for all services
```

---

## Method 2: Step-by-Step Install

For more control over the installation process.

### Step 1: Prepare the System

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install dependencies
sudo apt install -y curl apt-transport-https lsb-release gnupg2 software-properties-common

# Set system limits
cat << EOF | sudo tee /etc/sysctl.d/wazuh.conf
vm.max_map_count=262144
net.ipv4.tcp_max_syn_backlog=65535
net.core.somaxconn=65535
EOF

sudo sysctl -p /etc/sysctl.d/wazuh.conf
```

### Step 2: Install Wazuh Indexer

```bash
# Import GPG key
curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import && chmod 644 /usr/share/keyrings/wazuh.gpg

# Add repository
echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" | sudo tee -a /etc/apt/sources.list.d/wazuh.list

# Update and install
sudo apt update
sudo apt install -y wazuh-indexer
```

### Step 3: Configure Wazuh Indexer

Edit `/etc/wazuh-indexer/opensearch.yml`:

```yaml
network.host: 0.0.0.0
node.name: node-1
cluster.initial_master_nodes:
  - node-1
cluster.name: wazuh-cluster
path.data: /var/lib/wazuh-indexer
path.logs: /var/log/wazuh-indexer

plugins.security.ssl.http.enabled: true
plugins.security.ssl.http.pemcert_filepath: /etc/wazuh-indexer/certs/indexer.pem
plugins.security.ssl.http.pemkey_filepath: /etc/wazuh-indexer/certs/indexer-key.pem
plugins.security.ssl.http.pemtrustedcas_filepath: /etc/wazuh-indexer/certs/root-ca.pem
```

### Step 4: Install Wazuh Manager

```bash
# Install manager
sudo apt install -y wazuh-manager

# Start and enable service
sudo systemctl daemon-reload
sudo systemctl enable wazuh-manager
sudo systemctl start wazuh-manager

# Verify
sudo systemctl status wazuh-manager
```

### Step 5: Install Wazuh Dashboard

```bash
# Install dashboard
sudo apt install -y wazuh-dashboard

# Configure dashboard
sudo systemctl daemon-reload
sudo systemctl enable wazuh-dashboard
sudo systemctl start wazuh-dashboard
```

---

## Post-Installation Configuration

### Configure Email Alerts (Optional)

Edit `/var/ossec/etc/ossec.conf`:

```xml
<global>
  <email_notification>yes</email_notification>
  <smtp_server>smtp.gmail.com</smtp_server>
  <email_from>wazuh@yourdomain.com</email_from>
  <email_to>admin@yourdomain.com</email_to>
</global>
```

### Configure Log Retention

Edit `/var/ossec/etc/ossec.conf`:

```xml
<global>
  <logall>yes</logall>
  <logall_json>yes</logall_json>
  <log_alert_level>3</log_alert_level>
</global>
```

### Enable Active Response

```xml
<active-response>
  <disabled>no</disabled>
  <command>firewall-drop</command>
  <location>local</location>
  <rules_id>100002</rules_id>
  <timeout>600</timeout>
</active-response>
```

### Restart Manager After Changes

```bash
sudo systemctl restart wazuh-manager
```

---

## Verify Installation

### Check Service Status

```bash
# All services should show "active (running)"
sudo systemctl status wazuh-manager
sudo systemctl status wazuh-indexer  
sudo systemctl status wazuh-dashboard

# Check listening ports
sudo ss -tlnp | grep -E '(1514|1515|9200|443)'
```

Expected output:
```
LISTEN  0  128  *:1514   *:*  users:(("wazuh-authd",pid=...))
LISTEN  0  128  *:1515   *:*  users:(("wazuh-authd",pid=...))
LISTEN  0  128  *:9200   *:*  users:(("java",pid=...))
LISTEN  0  128  *:443    *:*  users:(("nginx",pid=...))
```

### Check Manager Logs

```bash
# View manager logs
sudo tail -f /var/ossec/logs/ossec.log

# Check for errors
sudo grep -i error /var/ossec/logs/ossec.log
```

### Verify Indexer Health

```bash
# Check cluster health (replace password)
curl -k -u admin:YOUR_PASSWORD https://localhost:9200/_cluster/health?pretty
```

Expected output:
```json
{
  "cluster_name" : "wazuh-cluster",
  "status" : "green",
  "number_of_nodes" : 1,
  ...
}
```

---

## Firewall Configuration

### Configure UFW (Ubuntu Firewall)

```bash
# Enable UFW
sudo ufw enable

# Allow SSH (don't lock yourself out!)
sudo ufw allow 22/tcp

# Allow Wazuh agent communication
sudo ufw allow 1514/tcp
sudo ufw allow 1514/udp
sudo ufw allow 1515/tcp

# Allow Dashboard access
sudo ufw allow 443/tcp

# Allow API access (optional, from trusted IPs only)
sudo ufw allow from 192.168.1.0/24 to any port 55000

# Verify rules
sudo ufw status verbose
```

### IPTables (Alternative)

```bash
# Allow agent traffic
sudo iptables -A INPUT -p tcp --dport 1514 -j ACCEPT
sudo iptables -A INPUT -p udp --dport 1514 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 1515 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -j ACCEPT

# Save rules
sudo iptables-save | sudo tee /etc/iptables/rules.v4
```

---

## Accessing the Dashboard

### Web Browser Access

1. Open a web browser
2. Navigate to: `https://192.168.1.100` (your Wazuh server IP)
3. Accept the self-signed certificate warning
4. Login with:
   - **Username:** admin
   - **Password:** (from installation output)

### First Login Steps

1. **Overview Dashboard**: Check the main security overview
2. **Agents**: Verify no agents are connected yet (expected)
3. **Management > Rules**: Browse default detection rules
4. **Settings**: Configure time zone and preferences

### Dashboard Navigation

| Section | Purpose |
|---------|---------|
| **Modules > Security Events** | View and investigate alerts |
| **Modules > Integrity Monitoring** | File integrity changes |
| **Modules > Vulnerabilities** | CVE detection |
| **Agents** | Manage connected endpoints |
| **Management > Rules** | Detection rules |
| **Management > Decoders** | Log parsing |

---

## Troubleshooting

### Common Issues

#### Issue: Dashboard not loading

```bash
# Check dashboard service
sudo systemctl status wazuh-dashboard

# Check logs
sudo tail -f /var/log/wazuh-dashboard/wazuh-dashboard.log

# Restart service
sudo systemctl restart wazuh-dashboard
```

#### Issue: Indexer not starting

```bash
# Check Java heap size
grep -i heap /etc/wazuh-indexer/jvm.options

# Check disk space
df -h

# Check logs
sudo tail -f /var/log/wazuh-indexer/wazuh-indexer.log
```

#### Issue: Manager not accepting agents

```bash
# Check authd process
ps aux | grep authd

# Restart authd
sudo /var/ossec/bin/wazuh-control restart

# Check firewall
sudo ufw status
```

#### Issue: High memory usage

```bash
# Reduce indexer heap (edit /etc/wazuh-indexer/jvm.options)
# Change -Xms4g and -Xmx4g to lower values for small labs:
-Xms2g
-Xmx2g

# Restart indexer
sudo systemctl restart wazuh-indexer
```

### Useful Commands

```bash
# Wazuh version
/var/ossec/bin/wazuh-control info

# List connected agents
/var/ossec/bin/agent_control -l

# Restart all Wazuh services
sudo systemctl restart wazuh-manager
sudo systemctl restart wazuh-indexer
sudo systemctl restart wazuh-dashboard

# View real-time alerts
sudo tail -f /var/ossec/logs/alerts/alerts.json | jq .
```

---

## Next Steps

After completing Wazuh server setup:

1. ➡️ **[Set up Windows Agent](windows-agent-setup.md)** - Install agent and Sysmon
2. ➡️ **[Set up Linux Agent](linux-agent-setup.md)** - Install agent and configure logging
3. ➡️ **[Import Detection Rules](../detections/)** - Add custom threat detection
4. ➡️ **[Configure Dashboards](../dashboards/wazuh_dashboards.md)** - Create visualizations

---

## Quick Reference

### Service Management

```bash
# Start/Stop/Restart
sudo systemctl start wazuh-manager
sudo systemctl stop wazuh-manager
sudo systemctl restart wazuh-manager

# Enable/Disable at boot
sudo systemctl enable wazuh-manager
sudo systemctl disable wazuh-manager
```

### Important Paths

| Path | Description |
|------|-------------|
| `/var/ossec/` | Wazuh manager root |
| `/var/ossec/etc/ossec.conf` | Main configuration |
| `/var/ossec/etc/rules/` | Detection rules |
| `/var/ossec/logs/` | Manager logs |
| `/var/ossec/logs/alerts/` | Alert files |
| `/etc/wazuh-indexer/` | Indexer configuration |
| `/etc/wazuh-dashboard/` | Dashboard configuration |

---

## Resources

- [Wazuh Official Documentation](https://documentation.wazuh.com/)
- [Wazuh GitHub Repository](https://github.com/wazuh/wazuh)
- [Wazuh Community Slack](https://wazuh.com/community/join-us-on-slack/)
