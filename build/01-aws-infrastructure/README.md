[Index](../README.md) · [Next: Windows 10 Endpoint →](../02-windows-endpoint/README.md)
# 01 — AWS Infrastructure

## Objective

To provision AWS EC2 instances to host the **SOC Automation Lab's** core components: **Wazuh Manager** and **TheHive**, offloading resource-intensive workloads to the cloud.

## Prerequisites

* Active AWS account (6-month free plan, $100 credit).
* SSH client (OpenSSH / Windows PowerShell).
* AWS project workspace: `SOC Automation Lab`.

## EC2 Instances

| Component | Instance Name | OS / AMI | Instance Type | Storage | Security Group | 
| --- | --- | --- | --- | --- | --- |
| **Wazuh** (Server, Indexer, Dashboard) | `Wazuh Manager` | Ubuntu Server 24.04 LTS  | `m7i-flex.large` | 50 GiB EBS | `soc-lab-sg`  |
| **TheHive** (Case Management) | `theHive` | Ubuntu Server 26.04 LTS | `m7i-flex.large` | 50 GiB EBS | `soc-lab-sg`   |

## Setup Steps

1. **Create Workspace:** Organize resources under the `SOC Automation Lab` project.
2. **Deploy Wazuh Manager:** Launch the EC2 instance with the specifications above and download `soc-wazuh-key.pem`.
3. **Restrict SSH private key permissions and connect (Windows):**
```powershell
icacls ".\soc-wazuh-key.pem" /inheritance:r
icacls ".\soc-wazuh-key.pem" /grant:r "$($env:USERNAME):(R)"
ssh -i "soc-wazuh-key.pem" ubuntu@<EC2_PUBLIC_DNS>

```


*(Linux/macOS equivalent: `chmod 400 soc-wazuh-key.pem`)*
4. **Verify Specs:** Run `neofetch` to confirm OS, kernel, CPU, and RAM.
5. **Deploy TheHive:** Launch the `theHive` instance reusing `soc-lab-sg` ( I should have used a separate one, but now its too late).

## Evidence

![AWS Console Home](../../evidence/01-aws-infrastructure/aws-account-console-home.png)
*AWS Console Home for the `SOC Automation Lab` project (account ID and user name redacted).*

![AWS Billing and Credits](../../evidence/01-aws-infrastructure/aws-billing-and-credits.png)
*AWS Free Plan billing overview showing the 6-month trial window and \$100 credit balance (user name redacted).*

![Wazuh EC2 Launch Config](../../evidence/01-aws-infrastructure/ec2-wazuh-launch-config.png)
*Launching the `Wazuh Manager` EC2 instance (`Ubuntu 24.04 LTS`, `m7i-flex.large`, 50 GiB EBS; account ID and user name redacted).*

![EC2 Connect Instance Page](../../evidence/01-aws-infrastructure/ec2-connect-instance-page.png)
*EC2 SSH connection summary confirming `3/3 checks passed` (account, instance, VPC, subnet, SG IDs, and public DNS redacted).*

![EC2 SSH Connection CLI](../../evidence/01-aws-infrastructure/ec2-ssh-connection-cli.png)
*Locking down `.pem` permissions on Windows with `icacls` and connecting via SSH (local user/host and public DNS redacted).*

![Wazuh EC2 Instance Specs](../../evidence/01-aws-infrastructure/ec2-wazuh-ubuntu-neofetch.png)
*Output of `neofetch` on the Wazuh Manager EC2 instance confirming Ubuntu 24.04.5 LTS, `m7i-flex.large`, 2 vCPUs, and ~7.6 GiB RAM.*

![TheHive EC2 Launch Config](../../evidence/01-aws-infrastructure/ec2-thehive-launch-config.png)
*Launching the `theHive` EC2 instance (`Ubuntu 26.04 LTS`, `m7i-flex.large`, 50 GiB EBS, `soc-lab-sg`; account ID and user name redacted).*

![Both EC2 Instances Running](../../evidence/01-aws-infrastructure/ec2-instances-running.png)
*AWS EC2 instances dashboard listing both `Wazuh Manager` and `theHive` (instance IDs and public DNS redacted).*

## Challenges and Notes

- **Shared Security Group (Defense-in-Depth Gap):** Reusing soc-lab-sg across both hosts weakens least-privilege isolation; split per-host rules for production.
- **AWS Free Plan Limits:** Stop idle `m7i-flex.large` instances to preserve the $100 free-plan balance.

## References

- [Amazon EC2 Documentation](https://docs.aws.amazon.com/ec2/)
- [AWS Free Tier](https://aws.amazon.com/free/)
- [OpenSSH Key Permissions on Windows (`icacls`)](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/icacls)
