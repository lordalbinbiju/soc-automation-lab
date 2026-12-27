[← TheHive Integration](../10-thehive-integration/README.md) · [Index](../../README.md) · [Next: Endpoint Response →](../12-endpoint-response/README.md)

# 11 — Email Notifications

## Objective

To send automated incident alert emails from Shuffle after VirusTotal enrichment, notifying the SOC analyst and prompting investigation in TheHive.

## Prerequisites

- Shuffle workflow completing VirusTotal scoring ([Stage 09](../09-virustotal-enrichment/README.md)).
- Recipient inbox for testing. A disposable [Temp Mail](https://temp-mail.org/) address was used during validation.

## Implementation

### 1. Create a Test Inbox

Generate a disposable inbox using Temp Mail to test email delivery without exposing a personal email address.

### 2. Configure the Email Node

Add Shuffle's **Email → Send Email** action (`Send email shuffle`) after the `VirusTotal score` node. Configure it as a parallel branch alongside `TheHive-CreateAlerts`.

### 3. Configure the Email Content

Set the recipient to the disposable test address and configure the subject and body.

**Subject:**
```text
[SOC Alert] $exec.text.win.eventdata.description Detected
```

**Email body:** Include a structured plain-text summary containing:

- Lab header: `SOC AUTOMATION LAB`
- Alert title and timestamp
- Hostname, Process ID, and command line
- VirusTotal result: `65 / 73` malicious detections
- Instruction to investigate the incident in TheHive

## Configuration

| Field | Value |
|---|---|
| App / Action | Shuffle Email (`send_email_shuffle`) |
| Sender | `email-app@shuffler.io` |
| Recipient | Disposable test inbox |
| Subject | `[SOC Alert] mimikatz for Windows Detected` |
| Execution | Parallel with `TheHive-CreateAlerts` |

## Verification

- Shuffle's execution debug panel returned:
  ```json
  {
    "success": true,
    "reason": "Email was successfully sent"
  }
  ```
- Confirmed receipt of the formatted alert email containing:
  - **Title:** `Mamma Mia! We just detected Mimikatz`
  - **Timestamp:** `2026-12-22 09:55:46.814`
  - **Hostname:** `DESKTOP-M1JOHF7`
  - **Command Line:** Execution path of the renamed `mamamia.exe`
  - **VirusTotal:** `65 / 73` malicious detections

> **Known Issue:** The Process ID field was blank in the test email. The Shuffle variable mapping requires correction and verification.

## Evidence

![Temp Mail Inbox Setup](../../evidence/10-workflow-testing/temp-mail-inbox-setup.png)

*Disposable inbox used for testing email delivery.*

![Shuffle Email Workflow Configuration](../../evidence/07-shuffle/shuffle-email-workflow-config.png)

*Email notification configured as a parallel branch.*

![Shuffle Email Send Success](../../evidence/07-shuffle/shuffle-email-send-success.png)

*Successful email execution in Shuffle.*

![Alert Email Received](../../evidence/10-workflow-testing/alert-email-received.png)

*Received Mimikatz alert email with VirusTotal enrichment.*

## Notes

- **Field Mapping:** Correct the missing Process ID mapping during workflow refinement.

## References

- [Shuffle — Email App and Documentation](https://shuffler.io/docs/apps)