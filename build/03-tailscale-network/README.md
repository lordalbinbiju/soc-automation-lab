[← Windows 10 Endpoint](../02-windows-endpoint/README.md) · [Index](../../README.md) · [Next: Wazuh Deployment →](../04-wazuh-deployment/README.md)

# 03 — Tailscale Private Network

## Objective

To establish a secure private network connecting the Windows 10 endpoint, SOC analyst workstation, and AWS EC2 instances using Tailscale, with MagicDNS enabled for device name resolution.

## Implementation

1. Create a Tailscale account and initialize a private tailnet.
2. Install and authenticate Tailscale on the following devices:
   - `soc-analyst` – Windows 11 workstation.
   - `windows10-endpoint` – Windows 10 VM.
   - `wazuh-manager` – AWS EC2 instance.
3. Add the TheHive EC2 instance (`thehive`) to the tailnet after its deployment in Stage 06.
4. Enable MagicDNS to allow communication using device hostnames.
5. Verify connectivity between the Windows endpoint and Wazuh Manager using:

   ```powershell
   ping wazuh-manager
   ```

## Configuration

| Device | Role | Platform |
|---|---|---|
| `soc-analyst` | Analyst workstation | Windows 11 |
| `windows10-endpoint` | Monitored endpoint | Windows 10 |
| `wazuh-manager` | Wazuh Manager | AWS Ubuntu |
| `thehive` | Alert and case management | AWS Ubuntu |

MagicDNS provides hostname-based access to lab services, eliminating the need to manage device IP addresses manually.

## Verification

- Confirm that all four devices appear in the Tailscale Admin Console.
- Verify MagicDNS resolution and connectivity between the Windows endpoint and Wazuh Manager.
- Confirm successful communication with **0% packet loss**.

## Evidence

![Tailscale Initial Devices](../../evidence/03-tailscale-network/tailscale-initial-devices.png)

*Initial tailnet configuration with the analyst workstation, Windows endpoint, and Wazuh Manager.*

![Tailscale MagicDNS Ping Test](../../evidence/03-tailscale-network/tailscale-magicdns-ping-test.png)

*Successful connectivity test using the Wazuh Manager hostname.*

![Tailscale All Four Devices](../../evidence/03-tailscale-network/tailscale-all-four-devices.png)

*Final tailnet configuration after adding TheHive server.*

## Challenges and Notes

- **Shuffle SaaS Connectivity:** Since Shuffle SaaS operates outside the private tailnet, temporary AWS security group rules allow it to communicate with TheHive and the Wazuh API. Self-hosting Shuffle within the tailnet is planned as a future improvement.

- **Active Response**: The endpoint quarantine script references the Wazuh Manager's Tailscale IP directly. Any change to this address requires updating the script.

- **Network Security:** Tailscale provides private connectivity between lab components without requiring management services to be exposed directly to the public internet.

## References

- [Tailscale Documentation](https://tailscale.com/kb/)
- [Tailscale MagicDNS](https://tailscale.com/kb/1081/magicdns/)
- [Tailscale SSH](https://tailscale.com/kb/1193/tailscale-ssh/)

