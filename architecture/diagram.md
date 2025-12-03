# Architecture Diagram

## Placeholder for Visual Diagram

Save your architecture diagram as `diagram.png` in this folder.

### Recommended Tools

- **Draw.io** (free): https://draw.io
- **Lucidchart**: https://lucidchart.com
- **Excalidraw** (free): https://excalidraw.com
- **Microsoft Visio**: Enterprise standard

### Diagram Should Include

1. **Wazuh Server**
   - Ubuntu 22.04 LTS
   - Three components: Manager, Indexer, Dashboard
   - IP: 192.168.1.100
   - Ports: 443, 1514, 1515, 9200

2. **Windows Endpoint**
   - Windows 10/11
   - Wazuh Agent + Sysmon
   - IP: 192.168.1.101

3. **Linux Endpoint**
   - Ubuntu 22.04
   - Wazuh Agent + Auditd
   - IP: 192.168.1.102

4. **Attack Box** (optional)
   - Kali Linux
   - Atomic Red Team
   - IP: 192.168.1.200

5. **Data Flow Arrows**
   - Agent → Manager (1514)
   - Enrollment (1515)
   - Dashboard access (443)

### ASCII Diagram Reference

```
                                    ┌─────────────────────────────────────┐
                                    │         WAZUH SERVER                │
                                    │     192.168.1.100                   │
                                    │     Ubuntu 22.04 LTS                │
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
              │   192.168.1.101         │    │   192.168.1.102     │      │
              │   Windows 10/11         │    │   Ubuntu 22.04      │      │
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
                           │  192.168.1.200  │
                           │  Kali Linux     │
                           │                 │
                           │  • Atomic Red   │
                           │    Team         │
                           └─────────────────┘
```
