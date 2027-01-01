# End-to-End Test Drill: Mimikatz Detection and Analyst-Approved Quarantine

A controlled end-to-end test validating the **SOC Automation Lab** pipeline using Mimikatz `2.2.0 (x64)` inside an isolated VirtualBox Windows 10 VM.

> **Lab Safety:** Perform this exercise strictly inside an isolated virtual machine with a rollback snapshot. Never disable Windows Defender protections or execute Mimikatz on production or personal host machines.

---

## 1. Objective

To validate the complete incident response pipeline, from Sysmon telemetry generation and Wazuh detection to VirusTotal enrichment, TheHive alert creation, analyst notification, approval, and endpoint quarantine.

## 2. Prerequisites

- Isolated Windows 10 VM with snapshot.
- Tailscale connectivity between `windows10-endpoint`, `soc-analyst`, `wazuh-manager`, and `thehive`.
- Wazuh Manager, Indexer and Dashboard operational.
- Custom Rule `100002` and `isolate-host` command configured.
- TheHive `5.8.3` running with the `SOC-lab` organisation.
- Shuffle workflows `SOC Automation Workflow` and `SOC Analyst Approval Notification` enabled.
- Endpoint scripts (`isolate-host.cmd` and `isolate-host.ps1`) deployed.
- Disposable test inbox available.

## 3. Test Scenario

Simulate execution of Mimikatz `2.2.0 (x64)` on `windows10-endpoint`, first using its original filename and then as `mamamia.exe`.

The test validates that Wazuh detects the executable using its PE `OriginalFileName` metadata rather than relying solely on its filename on disk.

## 4. Test Execution

The controlled test environment was prepared and the Mimikatz executable was executed under both filenames.

<details>
<summary><b>Evidence:</b></summary>

![Defender Downloads Exclusion](../evidence/10-workflow-testing/defender-downloads-exclusion.png)
*Configuring a folder exclusion for the Downloads directory to allow downloading test tools.*

![Mimikatz GitHub Download](../evidence/10-workflow-testing/mimikatz-github-download.png)
*Downloading the Mimikatz release archive directly from the official GitHub repository into the excluded directory.*

![Original Execution](../evidence/10-workflow-testing/mimikatz-execution.png)
*Executing the standard `mimikatz.exe` binary to verify baseline detection or behavioral alerting rules.*

![Renamed Execution](../evidence/10-workflow-testing/mimikatz-renamed-execution.png)
*Running the renamed executable to test whether detection relies on static file names rather than behavior or file hashes.*

</details>


## 5. Detection and Telemetry

- **Sysmon:** Event ID `1` (Process Create) recorded executable metadata, hashes, parent process, and command line. The event included `OriginalFileName: mimikatz.exe` and `FileVersion: 2.2.0.0`.
- **Wazuh Archives:** The event appeared in `/var/ossec/logs/archives/archives.json` and the `wazuh-archives-*` dashboard index.
- **Custom Detection:** Rule `100002` generated a level `15` alert for `mamamia.exe`, matching `win.eventdata.originalFileName` and mapping the detection to MITRE ATT&CK `T1003`.

<details>
<summary><b>Evidence:</b></summary>

![Sysmon Event ID 1](../evidence/10-workflow-testing/mimikatz-sysmon-event1.png)
*Capturing process creation telemetry (Event ID 1) in Sysmon to verify the execution metadata, command-line arguments, and file hashes.*

![Wazuh Mimikatz Alert](../evidence/10-workflow-testing/wazuh-mimikatz-alert-100002.png)
*Verifying that custom Wazuh rule ID `100002` successfully triggered an alert for the Mimikatz execution.*

![Wazuh Alert Fields](../evidence/10-workflow-testing/wazuh-mimikatz-alert-fields.png)
*Reviewing the parsed alert fields in the Wazuh dashboard to confirm accurate log decoding and field extraction.*

</details>


## 6. Alert Forwarding and Hash Extraction

Wazuh forwarded the Rule `100002` alert to Shuffle through its external integration webhook.

The `SOC Automation Workflow` received the JSON payload and executed successfully (`Status: FINISHED`).

The `Parse SHA256 hash` node extracted:

```text
61C0810A23580CF492A6BA4F7654566108331E7A4134C968C2D6A05261B2D8A1
```

## 7. VirusTotal Enrichment

The `Virustotal hash report` node queried VirusTotal API v3 and returned HTTP `200`.

| Analysis Category | Result |
|---|---:|
| Malicious | 65 |
| Undetected | 4 |
| Type Unsupported | 4 |
| **Total** | **73** |

The `VirusTotal score` node formatted the analysis statistics for downstream workflow actions.

*The VirusTotal web interface displayed `65 / 69`, excluding the four unsupported engines.(Again, somthing that i fixed later)*

<details>
<summary><b>Evidence</b></summary>

![](..\evidence\08-virustotal\shuffle-virustotal-analysis-stats.png)

</details>

## 8. TheHive Alert Creation

The `TheHive-CreateAlerts` node successfully created an alert in the `SOC-lab` organisation.

| Field | Observed Value |
|---|---|
| Title | `Mamma Mia! We just detected Mimikatz` |
| Severity | `HIGH` |
| TLP / PAP | `AMBER` / `AMBER` |
| Tags | `T1003` |
| Source | `wazuh` |
| Reference | `rule_id:100002` |
| VirusTotal Result | `65 / 73` |

The alert description included the VirusTotal detection summary, while the summary contained process information, PID `8204`, and the executable command line.

<details>
<summary><b>Evidence</b></summary>

![](..\evidence\06-thehive\thehive-automated-alert-details.png)

</details>

## 9. Analyst Notification

The `Send Email` node returned:

```json
{
  "success": true,
  "reason": "Email was successfully sent"
}
```

The disposable test inbox received `[SOC Alert] mimikatz for Windows Detected`, containing the incident summary, command line, and VirusTotal result.

**Known issue:** The Process ID field was blank in the received email.

<details>
<summary><b>Evidence</b></summary>

![](..\evidence\10-workflow-testing\alert-email-received.png)

</details>

## 10. Analyst Approval

The `SOC_Analyst_Action` node paused the main workflow and invoked the `SOC Analyst Approval Notification` subflow.

The analyst received an `[ACTION REQUIRED] Endpoint Quarantine Approval` email containing:

- `APPROVE QUARANTINE`
- `REJECT QUARANTINE`

After clicking `APPROVE QUARANTINE`, the callback returned:

```json
{
  "success": true,
  "execution_id": "",
  "authorization": ""
}
```

The main workflow resumed following the approval callback.
<details>
<summary><b>Evidence</b></summary>

![](..\evidence\10-workflow-testing\approval-email-action-links.png)

</details>

## 11. Endpoint Quarantine

After approval, Shuffle invoked `Wazuh Active Response to Quarantine` using `!isolate-host.cmd`.

The Wazuh API returned HTTP `200` with:

| Response Field | Value |
|---|---:|
| `total_affected_items` | 1 |
| `total_failed_items` | 0 |
| `error` | 0 |

<details>
<summary><b>Evidence</b></summary>

![](..\evidence\08-virustotal\shuffle-virustotal-analysis-stats.png)

</details>

## 12. Firewall Verification

The endpoint firewall configuration was checked using:

```powershell
Get-NetFirewallProfile | Format-Table Name, DefaultInboundAction, DefaultOutboundAction
```

**Observed firewall changes:**

| Profile | Before Quarantine | After Quarantine |
|---|---|---|
| Domain | Inbound: Block, Outbound: Allow | Inbound: Block, Outbound: Block |
| Private | Inbound: Block, Outbound: Allow | Inbound: Block, Outbound: Block |
| Public | Inbound: Block, Outbound: Allow | Inbound: Block, Outbound: Block |

Outbound traffic changed from `Allow` to `Block` across all three firewall profiles.

<details>
<summary><b>Evidence</b></summary>

![](..\evidence\08-virustotal\shuffle-virustotal-analysis-stats.png)

</details>

## YouTube Demonstration
[![SOC Automation Lab Demo](https://img.youtube.com/vi/aNLDd3fAlGY/maxresdefault.jpg)](https://www.youtube.com/watch?v=aNLDd3fAlGY)