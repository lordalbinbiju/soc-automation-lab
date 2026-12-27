[← Endpoint Response](../12-endpoint-response/README.md) · [Index](../../README.md)

# 13 — Analyst Approval Workflow (Human-in-the-Loop)

## Objective

To introduce a human-in-the-loop approval gate before endpoint quarantine, ensuring that isolation through Wazuh Active Response requires explicit SOC analyst authorization.

Shuffle sends an action-required email containing **Approve** and **Reject** links. The main workflow pauses until the analyst makes a decision, preventing automatic isolation based solely on a detection.

## Prerequisites

- Wazuh Active Response configured ([Stage 12](../12-endpoint-response/README.md)).
- Shuffle email delivery tested ([Stage 11](../11-email-notifications/README.md)).

## Implementation

### 1. Configure the User Input Trigger

In `SOC Automation Workflow`, add a **User Input** node named `SOC_Analyst_Action` between `Get API` and `Wazuh Active Response to Quarantine`.

Configure the following:

| Parameter | Value |
|---|---|
| Information | `$exec.text.win.eventdata.description detected on $exec.all_fields.agent.name` |
| Input Option | `Subflow` |
| Target Subflow | `SOC Analyst Approval Notification` |

The User Input node pauses the main workflow until the analyst responds through the approval links.

### 2. Create the Approval Subflow

Create a separate workflow named `SOC Analyst Approval Notification`.

Connect a **Subflow Trigger** (`SOC_Analyst_Approval_Trigger`) to an Email node (`Get Analyst Approval`).

Configure the email as follows:

| Field | Value |
|---|---|
| Recipient | Disposable test inbox |
| Subject | `[ACTION REQUIRED] Endpoint Quarantine Approval` |
| Action | Send Email |
| Format | HTML |

**Email body:**

```html
<h2>Security Incident: Quarantine Approval</h2>
<p>A suspicious activity detected : $exec.information</p>
<p><b>Do you approve endpoint isolation?</b></p>
<a href="$exec.api_continue">APPROVE QUARANTINE</a>
<br><br>
<a href="$exec.api_abort">REJECT QUARANTINE</a>
```

### 3. Test the Approval Workflow

1. Trigger the main workflow using a Mimikatz detection on `windows10-endpoint`.
2. Verify receipt of the `[ACTION REQUIRED] Endpoint Quarantine Approval` email.
3. Confirm that the email displays the detected activity and both approval links.
4. Click `APPROVE QUARANTINE`.
5. Verify that Shuffle resumes the paused execution and proceeds to `Wazuh Active Response to Quarantine`.

## Verification

- Received the approval email from `email-app@shuffler.io` on `23-12-2026 00:03:40`.
- Confirmed that both `APPROVE QUARANTINE` and `REJECT QUARANTINE` links were present.
- Clicking `APPROVE QUARANTINE` returned:

  ```json
  {
    "success": true,
    "execution_id": "",
    "authorization": ""
  }
  ```

- Confirmed that the approval callback succeeded and the paused workflow resumed toward the Active Response node.

**Note:** The callback response confirms approval handling, not successful endpoint isolation. Quarantine execution should be verified separately through Wazuh and the endpoint firewall.

## Evidence

![Shuffle User Input Approval Node](../../evidence/07-shuffle/shuffle-user-input-approval-node.png)

*User Input node connected to the approval subflow.*

![Shuffle Approval Subflow Configuration](../../evidence/07-shuffle/shuffle-approval-subflow-config.png)

*Dedicated subflow configured to send the approval email.*

![Approval Email Inbox](../../evidence/10-workflow-testing/approval-email-inbox.png)

*Test inbox showing the incident alert and approval notification.*

![Approval Email Action Links](../../evidence/10-workflow-testing/approval-email-action-links.png)

*Email containing explicit Approve and Reject links.*

![Shuffle Approval Callback Success](../../evidence/07-shuffle/shuffle-approval-callback-success.png)

*Successful approval callback after clicking the Approve link.*

## Challenges and Notes

- **Human-in-the-Loop:** Requiring analyst approval reduces the risk of disrupting legitimate endpoint activity through false-positive detections.
- **JWT Expiration:** The Wazuh JWT is retrieved before the workflow pauses. If approval takes longer than the token's validity period, the token may expire before Active Response executes. Move `Get API` after `SOC_Analyst_Action` to retrieve a fresh token.
- Shuffle occassionally takes a lot of time to realize the user input.

## References

- [Shuffle — User Input and Subflows](https://shuffler.io/docs/workflows#user-input)
- [NIST SP 800-61 Rev. 2 — Computer Security Incident Handling Guide](https://csrc.nist.gov/publications/detail/sp/800-61/rev-2/final)