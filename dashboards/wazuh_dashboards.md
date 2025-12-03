# 📊 Wazuh Dashboard Configuration Guide

This guide explains how to create and configure custom dashboards in Wazuh for effective security monitoring.

---

## 📋 Table of Contents

- [Accessing the Dashboard](#accessing-the-dashboard)
- [Dashboard Overview](#dashboard-overview)
- [Creating Custom Visualizations](#creating-custom-visualizations)
- [SOC Analyst Dashboards](#soc-analyst-dashboards)
- [Panel Configurations](#panel-configurations)
- [Saved Searches](#saved-searches)
- [Best Practices](#best-practices)

---

## Accessing the Dashboard

### Login
1. Open browser: `https://YOUR_WAZUH_SERVER_IP`
2. Accept self-signed certificate warning
3. Login with admin credentials
4. Default landing: Security Events Overview

### Navigation
- **Modules**: Security Events, Integrity Monitoring, Vulnerabilities
- **Management**: Rules, Decoders, Configuration
- **Agents**: Connected endpoints
- **Dev Tools**: Query interface (like Kibana)

---

## Dashboard Overview

### Default Dashboards

Wazuh includes pre-built dashboards for:

| Dashboard | Purpose |
|-----------|---------|
| **Security Events** | All alerts and events |
| **Integrity Monitoring** | File changes |
| **Vulnerabilities** | CVE detection |
| **MITRE ATT&CK** | Technique coverage |
| **Compliance** | PCI DSS, HIPAA, GDPR |

---

## Creating Custom Visualizations

### Access Visualization Builder

1. Navigate to **☰ Menu > Dashboard Management > Dashboards**
2. Click **Create dashboard**
3. Click **Create visualization**

### Visualization Types

| Type | Best For |
|------|----------|
| **Line Chart** | Trends over time |
| **Bar Chart** | Comparing categories |
| **Pie Chart** | Distribution percentages |
| **Data Table** | Detailed event listings |
| **Metric** | Single important values |
| **Gauge** | Threshold indicators |
| **Map** | Geographic data |

---

## SOC Analyst Dashboards

### Dashboard 1: Security Overview

**Purpose**: High-level view of security status

#### Panels to Include:

**Panel 1: Total Alerts (Last 24h)**
```
Type: Metric
Index: wazuh-alerts-*
Aggregation: Count
Time Range: Last 24 hours
```

**Panel 2: Alert Severity Distribution**
```
Type: Pie Chart
Index: wazuh-alerts-*
Bucket: Terms - rule.level
Filter: rule.level >= 7
```

**Panel 3: Top 10 Alert Rules**
```
Type: Horizontal Bar
Index: wazuh-alerts-*
Aggregation: Count
Bucket: Terms - rule.description
Size: 10
```

**Panel 4: Alerts Timeline**
```
Type: Line Chart
Index: wazuh-alerts-*
Aggregation: Count
Bucket: Date Histogram - @timestamp
Interval: 1 hour
```

---

### Dashboard 2: Authentication Monitoring

**Purpose**: Track login activity and failed attempts

#### Panels to Include:

**Panel 1: Failed Logins (24h)**
```
Type: Metric
Index: wazuh-alerts-*
Query: rule.groups: authentication_failed
Aggregation: Count
Time Range: Last 24 hours
```

**Panel 2: Failed Logins by Source IP**
```
Type: Data Table
Index: wazuh-alerts-*
Query: rule.groups: authentication_failed
Columns:
  - @timestamp
  - agent.name
  - data.srcip
  - data.dstuser
  - rule.description
Sort: @timestamp DESC
Size: 50
```

**Panel 3: Login Attempts Over Time**
```
Type: Area Chart
Index: wazuh-alerts-*
Query: rule.groups: authentication*
Aggregations:
  - Split Series: Terms - rule.groups
  - X-Axis: Date Histogram - @timestamp
```

**Panel 4: Top Source IPs (Failed Logins)**
```
Type: Horizontal Bar
Index: wazuh-alerts-*
Query: rule.groups: authentication_failed
Bucket: Terms - data.srcip
Size: 10
```

**Panel 5: Accounts Targeted**
```
Type: Tag Cloud
Index: wazuh-alerts-*
Query: rule.groups: authentication_failed
Bucket: Terms - data.dstuser
Size: 20
```

---

### Dashboard 3: Process Execution Monitoring

**Purpose**: Monitor process creation and suspicious activity

#### Panels to Include:

**Panel 1: Sysmon Process Events (24h)**
```
Type: Metric
Index: wazuh-alerts-*
Query: data.win.system.eventID: 1
Aggregation: Count
```

**Panel 2: Process Creation Timeline**
```
Type: Line Chart
Index: wazuh-alerts-*
Query: data.win.system.eventID: 1
Bucket: Date Histogram - @timestamp
Interval: 30 minutes
```

**Panel 3: Top Parent Processes**
```
Type: Pie Chart
Index: wazuh-alerts-*
Query: data.win.system.eventID: 1
Bucket: Terms - data.win.eventdata.parentImage
Size: 10
```

**Panel 4: PowerShell Executions**
```
Type: Data Table
Index: wazuh-alerts-*
Query: data.win.eventdata.image: *powershell* OR rule.groups: powershell
Columns:
  - @timestamp
  - agent.name
  - data.win.eventdata.user
  - data.win.eventdata.commandLine
Size: 50
```

**Panel 5: Command Line Analysis**
```
Type: Data Table
Index: wazuh-alerts-*
Query: data.win.eventdata.commandLine: *
Filter: rule.level >= 10
Columns:
  - @timestamp
  - agent.name
  - data.win.eventdata.image
  - data.win.eventdata.commandLine
Sort: @timestamp DESC
```

---

### Dashboard 4: MITRE ATT&CK Coverage

**Purpose**: Map alerts to ATT&CK framework

#### Panels to Include:

**Panel 1: Techniques Triggered (24h)**
```
Type: Metric
Index: wazuh-alerts-*
Query: rule.mitre.id: *
Aggregation: Unique Count - rule.mitre.id
```

**Panel 2: Top MITRE Techniques**
```
Type: Horizontal Bar
Index: wazuh-alerts-*
Query: rule.mitre.id: *
Bucket: Terms - rule.mitre.id
Size: 15
```

**Panel 3: Tactic Distribution**
```
Type: Pie Chart
Index: wazuh-alerts-*
Query: rule.mitre.tactic: *
Bucket: Terms - rule.mitre.tactic
```

**Panel 4: MITRE Events Timeline**
```
Type: Area Chart
Index: wazuh-alerts-*
Query: rule.mitre.id: *
Split Series: Terms - rule.mitre.tactic
X-Axis: Date Histogram - @timestamp
```

**Panel 5: Technique Details Table**
```
Type: Data Table
Index: wazuh-alerts-*
Query: rule.mitre.id: *
Columns:
  - @timestamp
  - agent.name
  - rule.mitre.id
  - rule.mitre.tactic
  - rule.description
Size: 100
```

---

### Dashboard 5: Malware & Threats

**Purpose**: Track malware detections and suspicious files

#### Panels to Include:

**Panel 1: Malware Detections**
```
Type: Metric
Index: wazuh-alerts-*
Query: rule.groups: (malware OR virus OR trojan OR ransomware)
Aggregation: Count
Time Range: Last 7 days
```

**Panel 2: Detection Timeline**
```
Type: Line Chart
Index: wazuh-alerts-*
Query: rule.groups: (malware OR antivirus)
Bucket: Date Histogram - @timestamp
```

**Panel 3: Affected Endpoints**
```
Type: Horizontal Bar
Index: wazuh-alerts-*
Query: rule.groups: malware
Bucket: Terms - agent.name
```

**Panel 4: Detection Details**
```
Type: Data Table
Index: wazuh-alerts-*
Query: rule.groups: (malware OR antivirus OR eicar)
Columns:
  - @timestamp
  - agent.name
  - rule.description
  - data.win.eventdata.targetFilename
Size: 50
```

---

### Dashboard 6: File Integrity Monitoring

**Purpose**: Track file system changes

#### Panels to Include:

**Panel 1: File Changes (24h)**
```
Type: Metric
Index: wazuh-alerts-*
Query: rule.groups: syscheck
Aggregation: Count
```

**Panel 2: Change Types**
```
Type: Pie Chart
Index: wazuh-alerts-*
Query: rule.groups: syscheck
Bucket: Terms - syscheck.event
```

**Panel 3: Top Modified Directories**
```
Type: Horizontal Bar
Index: wazuh-alerts-*
Query: rule.groups: syscheck
Bucket: Terms - syscheck.path
Size: 15
```

**Panel 4: FIM Events by Agent**
```
Type: Data Table
Index: wazuh-alerts-*
Query: rule.groups: syscheck
Columns:
  - @timestamp
  - agent.name
  - syscheck.event
  - syscheck.path
  - syscheck.md5_after
```

---

### Dashboard 7: Network Activity

**Purpose**: Monitor network connections (Sysmon Event ID 3)

#### Panels to Include:

**Panel 1: Network Connections (24h)**
```
Type: Metric
Index: wazuh-alerts-*
Query: data.win.system.eventID: 3
Aggregation: Count
```

**Panel 2: Top Destination IPs**
```
Type: Horizontal Bar
Index: wazuh-alerts-*
Query: data.win.system.eventID: 3
Bucket: Terms - data.win.eventdata.destinationIp
Size: 15
```

**Panel 3: Top Destination Ports**
```
Type: Pie Chart
Index: wazuh-alerts-*
Query: data.win.system.eventID: 3
Bucket: Terms - data.win.eventdata.destinationPort
Size: 10
```

**Panel 4: Connection Details**
```
Type: Data Table
Index: wazuh-alerts-*
Query: data.win.system.eventID: 3
Columns:
  - @timestamp
  - agent.name
  - data.win.eventdata.image
  - data.win.eventdata.destinationIp
  - data.win.eventdata.destinationPort
```

---

### Dashboard 8: Compliance Overview

**Purpose**: Track compliance-related events

#### Panels to Include:

**Panel 1: PCI DSS Alerts**
```
Type: Metric
Index: wazuh-alerts-*
Query: rule.pci_dss: *
Aggregation: Count
```

**Panel 2: Compliance Categories**
```
Type: Pie Chart
Index: wazuh-alerts-*
Query: rule.pci_dss: * OR rule.hipaa: * OR rule.gdpr: *
Bucket: Terms - rule.groups (filter compliance groups)
```

**Panel 3: Failed Compliance Checks**
```
Type: Data Table
Index: wazuh-alerts-*
Query: rule.pci_dss: * AND rule.level >= 10
Columns:
  - @timestamp
  - agent.name
  - rule.pci_dss
  - rule.description
```

---

## Saved Searches

### Useful Saved Searches

Create these saved searches for quick access:

**1. High Severity Alerts**
```
Query: rule.level >= 12
Columns: @timestamp, agent.name, rule.level, rule.description
Sort: @timestamp DESC
```

**2. Authentication Failures**
```
Query: rule.groups: authentication_failed
Columns: @timestamp, agent.name, data.srcip, data.dstuser, rule.description
```

**3. PowerShell Activity**
```
Query: rule.groups: powershell OR data.win.eventdata.image: *powershell*
Columns: @timestamp, agent.name, data.win.eventdata.commandLine
```

**4. Lateral Movement Indicators**
```
Query: rule.groups: (lateral_movement OR psexec OR wmi)
Columns: @timestamp, agent.name, rule.mitre.id, rule.description
```

**5. Persistence Mechanisms**
```
Query: rule.groups: (persistence OR run_key OR service_installed)
Columns: @timestamp, agent.name, rule.mitre.id, rule.description
```

---

## Best Practices

### Dashboard Design

1. **Hierarchy**: Place most important metrics at the top
2. **Time Ranges**: Use consistent time ranges across panels
3. **Colors**: Use red/yellow/green for severity indicators
4. **Refresh**: Set appropriate auto-refresh (5-15 minutes)
5. **Filtering**: Add filter controls for agents, rule levels

### Performance Tips

1. **Limit Results**: Use reasonable size limits (50-100)
2. **Time Filtering**: Avoid scanning all data unnecessarily
3. **Index Patterns**: Use specific index patterns when possible
4. **Aggregations**: Prefer aggregations over raw data for large datasets

### SOC Workflow Integration

1. **Shift Handoff Dashboard**: Create summary dashboard for shift changes
2. **Investigation Dashboard**: Detailed view for incident investigation
3. **Executive Dashboard**: High-level metrics for management
4. **Alert Triage Dashboard**: Focus on new/unacknowledged alerts

---

## Example Queries

### KQL Query Examples

```kql
# High severity alerts from specific agent
agent.name: "Windows-Workstation" AND rule.level >= 10

# Authentication failures in last hour
rule.groups: authentication_failed AND @timestamp >= now-1h

# PowerShell with encoded commands
data.win.eventdata.commandLine: *encodedcommand* OR data.win.eventdata.commandLine: *-enc*

# Lateral movement attempts
rule.mitre.tactic: "Lateral Movement"

# File integrity changes to /etc
rule.groups: syscheck AND syscheck.path: /etc/*
```

### Dev Tools Query Examples

```json
GET wazuh-alerts-*/_search
{
  "query": {
    "bool": {
      "must": [
        { "range": { "@timestamp": { "gte": "now-24h" }}},
        { "range": { "rule.level": { "gte": 10 }}}
      ]
    }
  },
  "size": 100,
  "sort": [{ "@timestamp": "desc" }]
}
```

---

## Next Steps

1. Create the dashboards described above
2. Customize based on your environment
3. Set up scheduled reports
4. Create alert notifications for critical events
5. Document your custom dashboards

---

## Additional Resources

- [Wazuh Dashboard Documentation](https://documentation.wazuh.com/current/user-manual/wazuh-dashboard/index.html)
- [OpenSearch Dashboards Guide](https://opensearch.org/docs/latest/dashboards/index/)
- [KQL Syntax Reference](https://opensearch.org/docs/latest/query-dsl/)

