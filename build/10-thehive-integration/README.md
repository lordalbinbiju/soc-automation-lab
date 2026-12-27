[← VirusTotal Enrichment](../09-virustotal-enrichment/README.md) · [Index](../../README.md) · [Next: Email Notifications →](../11-email-notifications/README.md)

# 10 — TheHive Alert Integration

## Objective

To integrate Shuffle with TheHive 5 and automatically create enriched security alerts using API authentication and a custom-compatible Shuffle integration.

> **Alerts vs. Cases:** The workflow creates TheHive Alerts for triage. Converting an alert into an investigation Case remains an analyst decision.

## Prerequisites

- TheHive `5.8.3` deployed with the `SOC-lab` organisation ([Stage 06](../06-thehive-deployment/README.md)).
- Shuffle workflow completing VirusTotal enrichment ([Stage 09](../09-virustotal-enrichment/README.md)).

## Implementation

### 1. Create a TheHive Service Account

Under **Organisation List → SOC-lab → Users**:

1. Create a Service user named `Shuffle`.
2. Set the login to `shuffle@thehive.local`.
3. Assign the `analyst` profile.
4. Generate an API key for authentication.

Store the API key securely. Do not include it in the repository.

### 2. Configure Network Access

Since Shuffle Cloud operates outside the Tailscale network, temporarily allow inbound TCP port `9000` in the AWS security group to enable communication with TheHive.

> **Security note:** The lab configuration allows access from `0.0.0.0/0` over HTTP. This is not suitable for production. Restrict access and use HTTPS or deploy Shuffle within the private network.

### 3. Fork and Configure the Shuffle TheHive App

The default Shuffle integration was incompatible with TheHive `5.8.3`.

1. Fork the existing app as `TheHive Fork`.
2. Configure Bearer authentication using the service account API key.
3. Set the TheHive endpoint.
4. Update the **POST `/api/v1/alert`** action to match TheHive 5's alert request format.
5. Escape newline characters in the description field to ensure valid JSON when sending Markdown content.

### 4. Configure Alert Field Mapping

Add the `TheHive-CreateAlerts` node after VirusTotal enrichment and map the workflow data:

| Field | Value |
|---|---|
| Type | `Internal` |
| Title | `$exec.title` |
| Source | `wazuh` |
| Source Reference | `rule_id:$exec.rule_id` |
| Severity | `HIGH` |
| TLP / PAP | `AMBER` / `AMBER` |
| Tags | `T1003` |
| Description | Host details and VirusTotal detection summary |
| Summary | Process name, PID, command line, and timestamp |


## Verification

Confirm that workflow execution creates an alert in TheHive with the following details:

| Field | Observed Result |
|---|---|
| Title | `Mamma Mia! We just detected Mimikatz` |
| Created By | `Shuffle` |
| Severity | `HIGH` |
| TLP / PAP | `AMBER` / `AMBER` |
| Status | `New` |
| MITRE Tag | `T1003` |
| Source | `wazuh` |
| Reference | `rule_id:100002` |
| VirusTotal Result | `65 of 73` detections |

The alert description includes the VirusTotal summary, while the summary contains the detected process, PID, command line, and timestamp.

**Observed detection-to-alert time:** Less than one second.

## Evidence

![TheHive Shuffle Service Account](../../evidence/06-thehive/thehive-shuffle-service-account.png)

*Creating the Shuffle service account.*

![TheHive Shuffle API Key](../../evidence/06-thehive/thehive-shuffle-api-key-ui.png)

*Generating the service account API key.*

![TheHive SOC-lab Users](../../evidence/06-thehive/thehive-soc-lab-users-list.png)

*Registered users in the SOC-lab organisation.*

![Shuffle TheHive Authentication](../../evidence/07-shuffle/shuffle-thehive-auth-config.png)

*Configuring TheHive API authentication in Shuffle.*

![Shuffle TheHive Fork](../../evidence/07-shuffle/shuffle-thehive5-fork-app.png)

*Custom TheHive 5 integration.*

![Shuffle TheHive Create Alert](../../evidence/07-shuffle/shuffle-thehive-create-alert-body.png)

*Updated alert request body.*

![Shuffle TheHive Alert Node](../../evidence/07-shuffle/shuffle-thehive-create-alert-node.png)

*Mapping Wazuh and VirusTotal data to TheHive alert fields.*

![TheHive Automated Alert List](../../evidence/06-thehive/thehive-automated-alert-list.png)

*Automatically created Mimikatz alert.*

![TheHive Automated Alert Details](../../evidence/06-thehive/thehive-automated-alert-details.png)

*Enriched alert details in TheHive.*

## Challenges and Notes

- **Integration Compatibility:** The default Shuffle app was incompatible with TheHive 5.8.3. Forking and updating the alert request resolved the integration issue.
- **Network Exposure:** Public HTTP access to port `9000` introduces security risks. Use HTTPS and restrict access or self-host Shuffle within the Tailscale network.

## References

- [TheHive 5 API — Create Alert](https://docs.strangebee.com/thehive/api-docs/)
- [TheHive — User and API Key Management](https://docs.strangebee.com/thehive/user-guides/organization/configure-organization/manage-users/)
- [Shuffle — App Creation and Forking](https://shuffler.io/docs/app_creation)