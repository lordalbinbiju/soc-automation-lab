[← Wazuh Deployment](../04-wazuh-deployment/README.md) · [Index](../../README.md) · [Next: TheHive Deployment →](../06-thehive-deployment/README.md)

# 05 — Sysmon Integration

## Objective

To install Microsoft Sysmon with the Sysmon Modular Balanced configuration on the Windows 10 endpoint and configure the Wazuh agent to collect Sysmon events for enhanced endpoint monitoring and detection.

## Implementation

### 1. Install Sysmon

1. Download Sysmon from [Microsoft Sysinternals](https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon).
2. Download the Balanced configuration from [Sysmon Modular](https://github.com/olafhartong/sysmon-modular).
3. Install Sysmon using an elevated PowerShell session:

   ```powershell
   .\sysmon64.exe -accepteula -i ..\sysmonconfig.xml
   ```

### 2. Automate Installation

Create and execute `scripts/install-sysmon.ps1` to automate the installation process.

The script downloads Sysmon and its configuration, installs the service, and verifies successful setup. It also supports updating an existing installation.

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\install-sysmon.ps1
```

### 3. Configure Wazuh Log Collection

Edit the Wazuh agent configuration file:

`C:\Program Files (x86)\ossec-agent\ossec.conf`

Add the following configuration before the closing `</ossec_config>` tag:

```xml
<localfile>
  <location>Microsoft-Windows-Sysmon/Operational</location>
  <log_format>eventchannel</log_format>
</localfile>
```

Restart the Wazuh agent service:

```powershell
Restart-Service WazuhSvc
```

### 4. Verify Event Ingestion

1. Generate a test process creation event using PowerShell:

   ```powershell
   powershell.exe -NoProfile -Command "Write-Output 'soc lab detection test'"
   ```

2. Open Wazuh Dashboard and navigate to **Discover**.
3. Query the `wazuh-alerts-*` index using DQL:

   ```text
   data.win.eventdata.commandLine: *soc*
   ```

4. Confirm that the generated event appears in the search results.


## Verification

- Confirm that the Sysmon service is running.
- Verify that Sysmon events appear in Windows Event Viewer.
- Confirm that the Wazuh Dashboard receives Sysmon telemetry.
- Verify successful detection of the controlled PowerShell execution event.

## Evidence

![Sysmon Manual Installation](../../evidence/05-sysmon/sysmon-manual-installation.png)

*Sysmon installation with the Modular Balanced configuration.*

![Sysmon Service Running](../../evidence/05-sysmon/sysmon-service-running.png)

*Verification of the running Sysmon service.*

![Sysmon Operational Event Log](../../evidence/05-sysmon/sysmon-operational-event-log.png)

*Sysmon events recorded in Windows Event Viewer.*

![Sysmon Automated Installation Script](../../evidence/05-sysmon/sysmon-automated-script-install.png)

*Automated Sysmon installation using the PowerShell script.*

![Wazuh Agent Sysmon Configuration](../../evidence/05-sysmon/wazuh-agent-sysmon-config.png)

*Wazuh agent configuration for Sysmon event collection.*

![Wazuh Sysmon Event Ingestion](../../evidence/05-sysmon/wazuh-sysmon-event-ingestion.png)

*Sysmon telemetry successfully received in Wazuh.*

![Wazuh PowerShell Detection Test](../../evidence/05-sysmon/wazuh-powershell-detection-test.png)

*Verification of PowerShell process telemetry using DQL.*

## Notes

- **Automated Installation:** The custom PowerShell script simplifies Sysmon installation and configuration updates.
- **Detection Coverage:** Sysmon provides additional process and file telemetry that supports custom detection rules and subsequent VirusTotal enrichment.
- **Test Scope:** The PowerShell command is a controlled telemetry verification test, not an attack simulation.

## Important Sysmon Event IDs (Must Know)

### High Priority

- **Event ID 1 → Process Creation**
  - Detect malware, scripts, and suspicious tools.

- **Event ID 3 → Network Connection**
  - Detect outbound C2 connections and data exfiltration.

- **Event ID 7 → Image Loaded**
  - Detect DLL injection and malicious libraries.

- **Event ID 11 → File Created**
  - Detect dropped malware files.

- **Event ID 13 → Registry Modified**
  - Detect persistence mechanisms (e.g., startup entries).

### Medium Priority

- **Event ID 8 → CreateRemoteThread**
  - Detect process injection.

- **Event ID 10 → Process Access**
  - Detect suspicious process access, including credential dumping (e.g., Mimikatz).

- **Event ID 22 → DNS Query**
  - Detect queries to suspicious domains.

## References

- [Microsoft Sysinternals – Sysmon](https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon)
- [Olaf Hartong – Sysmon Modular](https://github.com/olafhartong/sysmon-modular)
- [Wazuh – Log Data Collection](https://documentation.wazuh.com/current/user-manual/capabilities/log-data-collection/how-it-works.html)
- [MITRE ATT&CK – PowerShell (T1059.001)](https://attack.mitre.org/techniques/T1059/001/)
