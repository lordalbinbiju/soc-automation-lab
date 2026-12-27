[← AWS Infrastructure](../01-aws-infrastructure/README.md) · [Index](../../README.md) · [Next: Tailscale Network →](../03-tailscale-network/README.md)

# 02 — Windows 10 Endpoint

## Objective

To deploy a Windows 10 virtual machine using **Oracle VirtualBox** as the monitored endpoint for security telemetry collection, detection testing, and response simulations.

## Prerequisites

- Host machine with virtualization support enabled (Intel VT-x / AMD-V).
- Oracle VirtualBox installed.
- Windows 10 64-bit ISO image.

## Implementation

1. Create a Windows 10 Pro (22H2) virtual machine in Oracle VirtualBox.
2. Allocate 4 GB RAM and 4 vCPUs.
3. Install Windows 10 and configure a local user account.
4. Configure NAT networking to provide internet access without exposing the VM directly to the local network.

## Evidence

![Oracle VirtualBox Windows 10 VM Configuration](../../evidence/02-windows-endpoint/virtualbox-windows10-vm-config.png)
*Oracle VirtualBox Manager showing the `Windows10` VM running with 4 GB RAM, 4 vCPUs and NAT networking*


## References

- [Oracle VirtualBox User Manual](https://www.virtualbox.org/manual/)
- [Microsoft Windows 10 Lifecycle & Release Information](https://learn.microsoft.com/en-us/windows/release-health/)
