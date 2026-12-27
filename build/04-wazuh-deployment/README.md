[← Tailscale Network](../03-tailscale-network/README.md) · [Index](../../README.md) · [Next: Sysmon Integration →](../05-sysmon-integration/README.md)

# 04 — Wazuh Deployment & Agent Onboarding

## Objective

To deploy Wazuh in all-in-one mode on the AWS EC2 instance and onboard the Windows 10 endpoint for centralized security monitoring and telemetry collection over the Tailscale network.

## Implementation

### 1. Wazuh All-in-One Installation

1. Download the official Wazuh installation assistant on the `wazuh-manager` EC2 instance:

   ```bash
   curl -sO https://packages.wazuh.com/4.x/wazuh-install.sh
   ```

2. Run the installation assistant in all-in-one mode:

   ```bash
   sudo bash ./wazuh-install.sh -a
   ```

3. Wait for the installation to complete. The installer configures the Wazuh Manager, Indexer, and Dashboard on the same instance.
4. Note the generated administrator credentials and access the dashboard at:

   ```text
   https://wazuh-manager
   ```

### 2. Verify Wazuh Services

Confirm that the core services are running:

```bash
sudo systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard
```

All three services should return `active`.

### 3. Deploy the Windows Agent

1. Open the Wazuh Dashboard and navigate to **Agents Management → Summary → Deploy new agent**.
2. Select Windows as the operating system and configure:
   - Agent version: `4.14.11-1`
   - Manager address: `wazuh-manager.<tailnet-domain>.ts.net`
   - Agent name: `windows10-endpoint`
3. Download the Windows MSI installer from the official Wazuh package repository:

   ```powershell
   Invoke-WebRequest -Uri "https://packages.wazuh.com/4.x/windows/wazuh-agent-4.14.11-1.msi" -OutFile "$env:TEMP\wazuh-agent.msi"
   ```

4. Install and configure the agent using an elevated PowerShell session:

   ```powershell
   msiexec.exe /i "$env:TEMP\wazuh-agent.msi" /q WAZUH_MANAGER="wazuh-manager.<tailnet-domain>.ts.net" WAZUH_AGENT_NAME="windows10-endpoint"
   ```

5. Start the Wazuh agent service:

   ```powershell
   NET START Wazuh
   ```



## Verification

- Confirm that `wazuh-manager`, `wazuh-indexer`, and `wazuh-dashboard` services are active.
- Verify that the Wazuh Dashboard is accessible over Tailscale.
- Confirm that the Windows Wazuh agent service is running.
- Verify that `windows10-endpoint` appears as **Active** under Endpoints Summary.

## Evidence

![Wazuh Installation Complete](../../evidence/04-wazuh/wazuh-installation-complete.png)

*Successful completion of the Wazuh all-in-one installation.*

![Wazuh Services Active](../../evidence/04-wazuh/wazuh-services-active.png)

*Confirmation of active Wazuh services.*

![Wazuh Dashboard Overview](../../evidence/04-wazuh/wazuh-dashboard-overview.png)

*Wazuh Dashboard accessible over the private network.*

![Wazuh Deploy New Agent Page](../../evidence/04-wazuh/wazuh-deploy-agent-page.png)

*Windows agent deployment configuration.*

![Windows Wazuh Agent Installation](../../evidence/04-wazuh/windows-wazuh-agent-installation.png)

*Wazuh agent installation and service startup.*

![Windows Agent Connected](../../evidence/04-wazuh/windows-agent-connected.png)

*Windows endpoint successfully enrolled and reporting as Active.*

## Challenges and Notes

- **TLS Certificate:** Wazuh generates a self-signed certificate, resulting in browser security warnings. This is acceptable for the private lab environment.
- **Sysmon Integration:** The default Windows agent configuration does not collect Sysmon events. Sysmon installation and log ingestion are covered in Stage 05.
- **Deployment Architecture:** The all-in-one deployment is suitable for this single-endpoint lab but is not intended for production-scale environments.

## References

- [Wazuh All-in-One Installation](https://documentation.wazuh.com/current/quickstart.html)
- [Wazuh Windows Agent Deployment](https://documentation.wazuh.com/current/installation-guide/wazuh-agent/wazuh-agent-package-windows.html)
- [Wazuh Agent Verification](https://documentation.wazuh.com/current/user-manual/agent/agent-enrollment/verification/verify-agent-connection.html)
