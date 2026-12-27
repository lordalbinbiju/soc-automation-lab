[← Email Notifications](../11-email-notifications/README.md) · [Index](../../README.md) · [Next: Analyst Approval Workflow →](../13-analyst-approval-workflow/README.md)

# 12 — Endpoint Response (Wazuh Active Response)

## Objective

To implement firewall-based endpoint quarantine through Wazuh Active Response, blocking network traffic while preserving communication with the Wazuh Manager. Execution is gated by analyst approval in [Stage 13](../13-analyst-approval-workflow/README.md).

## Prerequisites

- Wazuh Manager and Windows endpoint connected.
- Wazuh API accessible from Shuffle.
- Endpoint scripts available in the project repository.

## Implementation

### 1. Create the Endpoint Response Scripts

Place the scripts in the Windows Wazuh agent's Active Response directory:

`C:\Program Files (x86)\ossec-agent\active-response\bin\`

**`isolate-host.ps1`**

The PowerShell script reads the Wazuh JSON input from standard input and handles two actions:

- **`add`:** Sets inbound and outbound firewall defaults to `Block` across Domain, Private, and Public profiles. Adds an outbound allow rule, `Wazuh-Isolation-Allow-Manager`, for the Wazuh Manager's IP address.
- **`delete`:** Restores the firewall defaults to inbound `Block` and outbound `Allow`, then removes the manager allow rule.

**`isolate-host.cmd`**

Use a command wrapper to execute the PowerShell script:

### 2. Register the Command on the Wazuh Manager

Add the following command definition inside `/var/ossec/etc/ossec.conf`:

```xml
<command>
  <name>isolate-host</name>
  <executable>isolate-host.cmd</executable>
  <timeout_allowed>no</timeout_allowed>
</command>
```

### 3. Configure Shuffle API Authentication

Add a Shuffle HTTP node (`Get API`) to retrieve a short-lived Wazuh API JWT:

```bash
curl -u wazuh:<WAZUH_API_PASSWORD> -k -X GET \
"https://<WAZUH_PUBLIC_IP>:55000/security/user/authenticate?raw=true"
```

The `-k` option bypasses certificate validation for the lab's self-signed certificate.

### 4. Trigger Active Response Through the Wazuh API

Configure the Shuffle **Wazuh Active Response** node using the `PUT Run command` action.

- **API endpoint:** `https://<WAZUH_PUBLIC_IP>:55000`
- **Authentication:** JWT returned by the previous node, passed using the `Apikey` header.
- **Command:** `!isolate-host.cmd`

The API request triggers the registered Active Response command. The exact request arguments and API node configuration should be verified against the saved Shuffle workflow.

## Verification

- Wazuh API returned HTTP `200`.
- Response reported:
  - `total_affected_items: 1`
  - `total_failed_items: 0`
  - `error: 0`
- Verified firewall profile changes using:

```powershell
Get-NetFirewallProfile | Format-Table Name, DefaultInboundAction, DefaultOutboundAction
```

Outbound traffic changed from `Allow` to `Block` across the Domain, Private, and Public profiles.

## Evidence

![Windows Firewall Quarantine Verified](../../evidence/09-endpoint-response/windows-firewall-quarantine-verified.png)

*Before-and-after firewall profiles showing outbound traffic blocked.*

![Windows Active Response Scripts](../../evidence/09-endpoint-response/windows-active-response-scripts.png)

*Active Response PowerShell script and command wrapper.*

<details>
<summary>Manager configuration and Shuffle API evidence</summary>

![Wazuh Manager Command Config](../../evidence/09-endpoint-response/wazuh-manager-command-config.png)

*Registering the custom Active Response command.*

![Shuffle Wazuh JWT HTTP Node](../../evidence/09-endpoint-response/shuffle-wazuh-jwt-http-node.png)

*Retrieving the Wazuh API JWT.*

![Shuffle Wazuh Active Response Node](../../evidence/09-endpoint-response/shuffle-wazuh-active-response-node.png)

*Configuring the Active Response API request.*

![Shuffle Wazuh Active Response Output](../../evidence/09-endpoint-response/shuffle-wazuh-active-response-output.png)

*Wazuh API response confirming command execution.*

</details>