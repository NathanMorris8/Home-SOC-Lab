# 🖥️ Virtual Machine Setup Guide

This guide walks you through setting up the complete Home SOC Lab environment using VirtualBox.

---

## 📋 Table of Contents

- [Prerequisites](#prerequisites)
- [Download Required Software](#download-required-software)
- [VM Specifications](#vm-specifications)
- [Part 1: Create Wazuh Server VM](#part-1-create-wazuh-server-vm)
- [Part 2: Create Windows Endpoint VM](#part-2-create-windows-endpoint-vm)
- [Part 3: Create Linux Endpoint VM](#part-3-create-linux-endpoint-vm)
- [Part 4: Network Configuration](#part-4-network-configuration)
- [Part 5: Verify Connectivity](#part-5-verify-connectivity)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Host Machine Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| **CPU** | 4 cores | 8+ cores |
| **RAM** | 16 GB | 32 GB |
| **Storage** | 100 GB free | 200 GB SSD |
| **OS** | Windows 10/11, macOS, Linux | Any |

### Enable Virtualization

**Windows:**
1. Restart and enter BIOS/UEFI (usually F2, F10, DEL, or ESC during boot)
2. Find "Virtualization Technology" or "VT-x" / "AMD-V"
3. Enable it and save

**Verify in Windows:**
```powershell
# Open PowerShell and run:
systeminfo | findstr "Virtualization"
# Should show: Virtualization Enabled In Firmware: Yes
```

**macOS:** Virtualization is enabled by default on Intel Macs. For Apple Silicon (M1/M2), use UTM instead of VirtualBox.

---

## Download Required Software

### 1. VirtualBox (Free)

Download from: https://www.virtualbox.org/wiki/Downloads

- Windows: `VirtualBox-7.x.x-Win.exe`
- macOS: `VirtualBox-7.x.x-OSX.dmg`
- Linux: Use package manager or download

**Also install:** VirtualBox Extension Pack (same page)

### 2. Operating System ISOs

| OS | Download Link | Size |
|----|---------------|------|
| **Ubuntu 22.04 Server** | [ubuntu.com/download/server](https://ubuntu.com/download/server) | ~2 GB |
| **Ubuntu 22.04 Desktop** | [ubuntu.com/download/desktop](https://ubuntu.com/download/desktop) | ~4 GB |
| **Windows 10/11** | [microsoft.com/software-download](https://www.microsoft.com/software-download/windows10ISO) | ~5 GB |

> **Tip:** For Windows, you can use the Evaluation version (90 days free) from the [Microsoft Evaluation Center](https://www.microsoft.com/en-us/evalcenter/)

---

## VM Specifications

### Overview

| VM Name | OS | RAM | CPU | Disk | Network |
|---------|-----|-----|-----|------|---------|
| **Wazuh-Server** | Ubuntu 22.04 Server | 8 GB | 4 cores | 80 GB | NAT + Host-Only |
| **Windows-Endpoint** | Windows 10/11 | 4 GB | 2 cores | 50 GB | Host-Only |
| **Linux-Endpoint** | Ubuntu 22.04 Desktop | 2 GB | 2 cores | 30 GB | Host-Only |

### Network Design

```
                    Internet
                        │
                        │ (NAT - Adapter 1)
                        ▼
            ┌──────────────────────┐
            │    Wazuh Server      │
            │    192.168.56.10     │
            │    Ubuntu 22.04      │
            └──────────┬───────────┘
                       │
                       │ Host-Only Network (Adapter 2)
                       │ 192.168.56.0/24
       ┌───────────────┼───────────────┐
       │               │               │
       ▼               ▼               ▼
┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│   Windows    │ │    Linux     │ │  Your Host   │
│   Endpoint   │ │   Endpoint   │ │   Machine    │
│ 192.168.56.11│ │ 192.168.56.12│ │ 192.168.56.1 │
└──────────────┘ └──────────────┘ └──────────────┘
```

---

## Part 1: Create Wazuh Server VM

### Step 1: Create the Virtual Machine

1. Open VirtualBox
2. Click **New**
3. Configure:
   - **Name:** `Wazuh-Server`
   - **Folder:** Choose your VM storage location
   - **ISO Image:** Select Ubuntu 22.04 Server ISO
   - **Type:** Linux
   - **Version:** Ubuntu (64-bit)
4. Click **Next**

### Step 2: Hardware Configuration

- **Base Memory:** 8192 MB (8 GB)
- **Processors:** 4 CPUs
- **Enable EFI:** Optional (leave unchecked for simplicity)

### Step 3: Virtual Hard Disk

- **Create a virtual hard disk now**
- **Disk Size:** 80 GB
- **Pre-allocate Full Size:** Optional (improves performance)

### Step 4: Complete Creation

Click **Finish** to create the VM.

### Step 5: Configure Settings

Before starting, configure additional settings:

1. Select `Wazuh-Server` → Click **Settings**

2. **System → Processor:**
   - Enable PAE/NX

3. **Network → Adapter 1:**
   - Attached to: **NAT**
   - (This provides internet access)

4. **Network → Adapter 2:**
   - Enable Network Adapter
   - Attached to: **Host-only Adapter**
   - Name: vboxnet0 (create if needed)

### Step 6: Create Host-Only Network (if needed)

1. Go to **File → Host Network Manager** (or Tools → Network)
2. Click **Create**
3. Configure:
   - **IPv4 Address:** 192.168.56.1
   - **IPv4 Network Mask:** 255.255.255.0
4. **DHCP Server tab:**
   - Disable DHCP (we'll use static IPs)

### Step 7: Install Ubuntu Server

1. Start the VM
2. Follow Ubuntu installation:
   - Language: English
   - Keyboard: Your layout
   - Installation type: Ubuntu Server
   - Network: Accept defaults (configure static IP later)
   - Storage: Use entire disk
   - Profile:
     - Name: `wazuh`
     - Server name: `wazuh-server`
     - Username: `wazuh`
     - Password: (choose secure password)
   - SSH: Install OpenSSH server ✓
   - Featured snaps: Skip
3. Wait for installation to complete
4. Reboot when prompted

### Step 8: Configure Static IP

After first boot, login and configure networking:

```bash
# Check network interfaces
ip a

# Edit netplan configuration
sudo nano /etc/netplan/00-installer-config.yaml
```

Replace contents with:

```yaml
network:
  version: 2
  ethernets:
    enp0s3:
      dhcp4: true
    enp0s8:
      addresses:
        - 192.168.56.10/24
```

Apply changes:

```bash
sudo netplan apply

# Verify
ip a
```

### Step 9: Update System

```bash
sudo apt update && sudo apt upgrade -y
sudo reboot
```

### Step 10: Install Wazuh

Follow the guide in [wazuh-setup.md](wazuh-setup.md) or run:

```bash
curl -sO https://packages.wazuh.com/4.7/wazuh-install.sh
chmod +x wazuh-install.sh
sudo ./wazuh-install.sh -a
```

**Save the admin password displayed at the end!**

---

## Part 2: Create Windows Endpoint VM

### Step 1: Create the Virtual Machine

1. Click **New** in VirtualBox
2. Configure:
   - **Name:** `Windows-Endpoint`
   - **ISO Image:** Select Windows 10/11 ISO
   - **Type:** Microsoft Windows
   - **Version:** Windows 10 (64-bit) or Windows 11 (64-bit)
3. Click **Next**

### Step 2: Hardware Configuration

- **Base Memory:** 4096 MB (4 GB)
- **Processors:** 2 CPUs

### Step 3: Virtual Hard Disk

- **Disk Size:** 50 GB

### Step 4: Configure Network

1. Settings → **Network → Adapter 1:**
   - Attached to: **Host-only Adapter**
   - Name: vboxnet0

### Step 5: Install Windows

1. Start the VM
2. Follow Windows installation
3. Create a local account (skip Microsoft account)
4. Complete setup

### Step 6: Configure Static IP

1. Open **Settings → Network & Internet → Ethernet → Edit**
2. Configure:
   - IP assignment: Manual
   - IPv4: On
   - IP address: `192.168.56.11`
   - Subnet mask: `255.255.255.0`
   - Gateway: `192.168.56.1`
   - DNS: `8.8.8.8`
3. Save

### Step 7: Install VirtualBox Guest Additions

1. VM menu → **Devices → Insert Guest Additions CD**
2. Run `VBoxWindowsAdditions.exe`
3. Reboot

### Step 8: Install Wazuh Agent & Sysmon

Follow [windows-agent-setup.md](windows-agent-setup.md) or use the scripts:

```powershell
# From this project's scripts folder
.\scripts\windows\install-sysmon.ps1
.\scripts\windows\enable-powershell-logging.ps1
```

---

## Part 3: Create Linux Endpoint VM

### Step 1: Create the Virtual Machine

1. Click **New** in VirtualBox
2. Configure:
   - **Name:** `Linux-Endpoint`
   - **ISO Image:** Select Ubuntu 22.04 Desktop ISO
   - **Type:** Linux
   - **Version:** Ubuntu (64-bit)

### Step 2: Hardware Configuration

- **Base Memory:** 2048 MB (2 GB)
- **Processors:** 2 CPUs

### Step 3: Virtual Hard Disk

- **Disk Size:** 30 GB

### Step 4: Configure Network

1. Settings → **Network → Adapter 1:**
   - Attached to: **Host-only Adapter**
   - Name: vboxnet0

### Step 5: Install Ubuntu Desktop

1. Start the VM
2. Choose "Install Ubuntu"
3. Follow installation wizard
4. Create user account
5. Complete and reboot

### Step 6: Configure Static IP

1. Open **Settings → Network**
2. Click gear icon next to your connection
3. **IPv4 tab:**
   - Method: Manual
   - Address: `192.168.56.12`
   - Netmask: `255.255.255.0`
   - Gateway: `192.168.56.1`
   - DNS: `8.8.8.8`
4. Apply and reconnect

### Step 7: Install Wazuh Agent

Follow [linux-agent-setup.md](linux-agent-setup.md) or:

```bash
# Install agent
curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import && chmod 644 /usr/share/keyrings/wazuh.gpg

echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" | sudo tee -a /etc/apt/sources.list.d/wazuh.list

sudo apt update
WAZUH_MANAGER="192.168.56.10" sudo apt install -y wazuh-agent

sudo systemctl enable wazuh-agent
sudo systemctl start wazuh-agent
```

### Step 8: Configure Logging

Run the scripts from this project:

```bash
sudo bash scripts/linux/syslog-forwarder.sh
sudo bash scripts/linux/auditd-rules.sh
```

---

## Part 4: Network Configuration

### Verify Host-Only Network

On your **host machine**, verify the network:

**Windows:**
```powershell
ipconfig
# Look for: VirtualBox Host-Only Network
# IP should be: 192.168.56.1
```

**macOS/Linux:**
```bash
ifconfig
# Look for: vboxnet0
# IP should be: 192.168.56.1
```

### IP Address Summary

| Machine | IP Address | Hostname |
|---------|------------|----------|
| Host (Your PC) | 192.168.56.1 | - |
| Wazuh Server | 192.168.56.10 | wazuh-server |
| Windows Endpoint | 192.168.56.11 | windows-endpoint |
| Linux Endpoint | 192.168.56.12 | linux-endpoint |

---

## Part 5: Verify Connectivity

### From Host Machine

```bash
# Ping all VMs
ping 192.168.56.10  # Wazuh Server
ping 192.168.56.11  # Windows Endpoint
ping 192.168.56.12  # Linux Endpoint
```

### From Wazuh Server

```bash
# Test connectivity to endpoints
ping 192.168.56.11
ping 192.168.56.12

# Check Wazuh services
sudo systemctl status wazuh-manager
sudo systemctl status wazuh-indexer
sudo systemctl status wazuh-dashboard
```

### Access Wazuh Dashboard

1. Open browser on host machine
2. Navigate to: `https://192.168.56.10`
3. Accept self-signed certificate warning
4. Login with admin credentials

### Verify Agents Connected

In Wazuh Dashboard:
1. Go to **Agents**
2. You should see:
   - `Windows-Endpoint` (Active)
   - `Linux-Endpoint` (Active)

Or via command line on Wazuh server:
```bash
sudo /var/ossec/bin/agent_control -l
```

---

## Troubleshooting

### VM Won't Start

**Error: "VT-x is not available"**
- Enable virtualization in BIOS (see Prerequisites)

**Error: "Kernel driver not installed"**
- Reinstall VirtualBox
- On Linux: `sudo /sbin/vboxconfig`

### Network Issues

**VMs can't communicate:**

1. Verify Host-Only network exists:
   - File → Host Network Manager
   - Ensure vboxnet0 exists with IP 192.168.56.1

2. Check VM network adapters:
   - All endpoints should use Host-only Adapter

3. Check firewall on VMs:
   ```bash
   # Linux
   sudo ufw status
   sudo ufw allow from 192.168.56.0/24
   
   # Windows: Disable firewall temporarily for testing
   ```

**Wazuh Server has no internet:**
- Ensure NAT adapter is enabled on Adapter 1

### Agent Not Connecting

1. Check agent status:
   ```bash
   # Linux
   sudo systemctl status wazuh-agent
   
   # Windows (PowerShell)
   Get-Service WazuhSvc
   ```

2. Verify connectivity to manager:
   ```bash
   nc -zv 192.168.56.10 1514
   nc -zv 192.168.56.10 1515
   ```

3. Check agent configuration:
   ```bash
   # Linux
   cat /var/ossec/etc/ossec.conf | grep -A5 "<server>"
   
   # Windows
   type "C:\Program Files (x86)\ossec-agent\ossec.conf" | findstr server
   ```

### Wazuh Dashboard Not Loading

```bash
# Check services
sudo systemctl status wazuh-dashboard

# Check logs
sudo tail -f /var/log/wazuh-dashboard/wazuh-dashboard.log

# Restart all services
sudo systemctl restart wazuh-manager
sudo systemctl restart wazuh-indexer
sudo systemctl restart wazuh-dashboard
```

---

## Quick Reference

### VM Management Commands

```bash
# VBoxManage CLI examples
VBoxManage list vms                    # List all VMs
VBoxManage list runningvms             # List running VMs
VBoxManage startvm "Wazuh-Server" --type headless  # Start VM headless
VBoxManage controlvm "Wazuh-Server" poweroff       # Power off VM
```

### Take Snapshots!

Before making major changes, take snapshots:

1. Select VM → **Machine → Take Snapshot**
2. Name it descriptively: "Clean install" or "Before Wazuh"

### Resource Management

If your host is running slow:
- Start only VMs you're actively using
- Reduce Windows VM RAM to 3GB
- Use headless mode for Wazuh server

---

## Next Steps

1. ✅ All VMs created and networked
2. ➡️ [Install Wazuh Server](wazuh-setup.md)
3. ➡️ [Configure Windows Agent](windows-agent-setup.md)
4. ➡️ [Configure Linux Agent](linux-agent-setup.md)
5. ➡️ [Import Detection Rules](../detections/)
6. ➡️ [Run Attack Simulations](../simulations/attack_simulations.md)

