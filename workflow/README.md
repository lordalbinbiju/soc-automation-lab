# End-to-End Incident Response Workflow

This document explains how every component of the **SOC Automation Lab** operates together as a single, integrated incident response pipeline — from endpoint telemetry generation to **analyst-approved** quarantine.

![End-to-End Incident Response Workflow](../diagrams/workflow-diagram.png)
*Complete pipeline showing telemetry ingestion, VirusTotal enrichment, parallel alerting/email notification, and the human-in-the-loop approval gate before endpoint containment.*

---

## Workflow Overview

The pipeline automates the repetitive triage steps (log collection, detection, hash extraction, threat intelligence lookup, alert formatting, and analyst notification) while intentionally preserving **human judgment** at the high-impact containment step (endpoint quarantine).

## Components Involved

| Component | Role in Pipeline | Build Reference |
| --- | --- | --- |
| Windows 10 Endpoint | Generates process telemetry & runs quarantine script | [02](../build/02-windows-endpoint/README.md), [05](../build/05-sysmon-integration/README.md), [12](../build/12-endpoint-response/README.md) |
| Tailscale Tailnet | Encrypted transport between endpoint, manager & analyst PC | [03](../build/03-tailscale-network/README.md) |
| Wazuh Manager (EC2) | Stores alerts/archives, evaluates rules, fires webhook & executes AR API | [04](../build/04-wazuh-deployment/README.md), [07](../build/07-wazuh-archives-and-detection/README.md) |
| Shuffle SOAR (SaaS) | Orchestrates enrichment, alerting, email & approval subflow | [08](../build/08-shuffle-integration/README.md)–[13](../build/13-analyst-approval-workflow/README.md) |
| VirusTotal API v3 | Returns multi-vendor file hash reputation stats | [09](../build/09-virustotal-enrichment/README.md) |
| TheHive 5 (EC2) | Stores structured alerts for analyst triage & case promotion | [06](../build/06-thehive-deployment/README.md), [10](../build/10-thehive-integration/README.md) |
| SOC Analyst Endpoint | Receives alerts/approval emails & approves/rejects quarantine | [11](../build/11-email-notifications/README.md), [13](../build/13-analyst-approval-workflow/README.md) |

---

## Step-by-Step Pipeline

### 1. Triggering Mechanism (Detection & Webhook)

1. A process executes on `windows10-endpoint` (e.g., Mimikatz or a renamed binary whose PE `OriginalFileName` is `mimikatz.exe`).
2. **Sysmon v15.3** writes Event ID `1` (`Process Create`) to `Microsoft-Windows-Sysmon/Operational` containing hashes, PE metadata, parent process, and full command line.
3. **Wazuh Agent v4.14.11** forwards the event over Tailscale to the **Wazuh Manager**.
4. Wazuh records the event in `archives.json` (`wazuh-archives-*`) and evaluates detection rules. In our test-drill, **Custom Rule `100002`** fires at **level `15`** (MITRE `T1003`).
5. Wazuh's external integration pushes the alert JSON to Shuffle's HTTPS webhook trigger (**`Wazuh_alerts`**).

### 2. Alert Processing & Hash Extraction

Shuffle's **`Parse SHA256 hash`** node (Shuffle Tools → `regex_capture_group`) scans `$exec.all_fields.full_log.win.eventdata.hashes` with:

```text
SHA256=([a-fA-F0-9]{64})
```

This isolates the 64-character SHA-256 digest into `$parse_sha256_hash.group_0.#`.

### 3. VirusTotal Threat Intelligence Enrichment

1. **`Virustotal hash report`** (`Virustotal v3` → `GET Get a hash report`) queries VirusTotal API v3 with the extracted hash.
2. From `body.data.attributes.last_analysis_stats`, the **`VirusTotal score`** inline Python node (`execute_python`) calculates the malicious detection count against total engine entries (observed: **`65 / 73`** for Mimikatz).

### 4. Parallel Triage Outputs (TheHive + Email)

Branching off **`VirusTotal score`**:

- **`TheHive-CreateAlerts`** (`TheHive Fork` → `POST /api/v1/alert`): Creates an `Internal` alert in organisation `SOC-lab` with `Severity: HIGH`, `TLP:AMBER`, `PAP:AMBER`, tag `T1003`, source `wazuh`, reference `rule_id:100002`, Markdown VirusTotal callout box, and process summary. *(Analysts can then promote the alert to a Case for full investigation.)*
- **`Send Email`** (`send_email_shuffle`): Sends a formatted plain-text incident summary (title, timestamp, hostname, command line, VT score, and prompt to investigate in TheHive) to the analyst's test inbox.

### 5. Analyst Approval Gate (Containment Branch)

Branching from **`Virustotal hash report`** *(note: as actually wired in the current Shuffle canvas)*:

1. **`Get API`** (HTTP `Curl` node): Calls `GET /security/user/authenticate?raw=true` on the Wazuh Server API (`:55000`) to obtain a short-lived JWT token. *(Recommended improvement: move this node after the approval gate so tokens cannot expire while waiting for a human response. I did this part later!)*
2. **`SOC_Analyst_Action`** (User Input node): Pauses workflow execution and triggers the **`SOC Analyst Approval Notification`** subflow.
3. The subflow sends an HTML email (`[ACTION REQUIRED] Endpoint Quarantine Approval`) containing the event summary plus **`APPROVE QUARANTINE`** and **`REJECT QUARANTINE`** links.
4. Only after the analyst clicks **`APPROVE QUARANTINE`** does Shuffle resume the main workflow.

### 6. Endpoint Quarantine Execution

1. **`Wazuh Active Response to Quarantine`** (`Wazuh` → `PUT Run command`) sends `!isolate-host.cmd` with the JWT to the Wazuh Manager API.
2. Wazuh dispatches the command to the Windows agent, which runs `isolate-host.cmd` → `isolate-host.ps1`.
3. Windows Defender Firewall switches `Domain`, `Private`, and `Public` profiles to **`DefaultInboundAction: Block`** and **`DefaultOutboundAction: Block`**, while adding an outbound allow rule (`Wazuh-Isolation-Allow-Manager`) to `<WAZUH_MANAGER_IP>` so management visibility is preserved.

---

## Verification & Expected Outcomes

| Stage | Expected Outcome | Confirmed in Lab? |
| --- | --- | --- |
| Telemetry & Rule `100002` | Level `15` alert generated even when binary is renamed | Yes |
| Webhook & Hash Parse | SHA-256 hash extracted cleanly into `group_0[0]` | Yes |
| VirusTotal Enrichment | HTTP `200`, `malicious: 65`, `total: 73` | Yes |
| TheHive Alert | New `HIGH` alert in `SOC-lab` queue with VT info box | Yes |
| Alert Email | Sent (`success: true`) and received  | Yes |
| Approval Email & Click | `APPROVE QUARANTINE` returns `{"success": true}` | Yes |
| Endpoint Quarantine | Firewall outbound switched `Allow` → `Block` on all 3 profiles | Yes *(allow-rule listing & `delete` rollback not captured)* |

See [`test-drill.md`](test-drill.md) for the step-by-step Mimikatz validation drill.

---

## YouTube Demonstration

[![SOC Automation Lab Demo](https://img.youtube.com/vi/aNLDd3fAlGY/maxresdefault.jpg)](https://www.youtube.com/watch?v=aNLDd3fAlGY)