# SOC Automation Lab

A hands-on, hybrid **Security Operations Center (SOC) automation lab** demonstrating end-to-end endpoint telemetry collection, custom threat detection, automated VirusTotal enrichment, TheHive alert management, email notifications, and **analyst-approved** endpoint quarantine.

> **Scope Disclaimer:** This is an educational and experimental cybersecurity lab built to study how open-source security tools and SOAR automation integrate across an incident response lifecycle. It is **not** a production-ready SOC deployment.

---

## Project Overview

This project integrates five components into a unified security detection and response pipeline.

1. **Windows 10 Endpoint:** VirtualBox VM running Sysmon, Wazuh Agent, and custom Active Response quarantine scripts.
2. **Wazuh Manager:** AWS EC2 instance running the all-in-one Wazuh stack with JSON archives enabled.
3. **TheHive 5:** Separate AWS EC2 instance running TheHive 5.8.3, backed by Cassandra and Elasticsearch.
4. **Shuffle SOAR:** Hosted on Shuffle SaaS, automating alert ingestion, SHA-256 extraction, VirusTotal enrichment, reputation scoring, TheHive alert creation, email notifications, and approval-based quarantine.
5. **SOC Analyst Endpoint:** Personal Windows 11 workstation connected through Tailscale for dashboard access, alert investigation, and approval or rejection of containment actions.

---

## Objectives

- To establish centralized endpoint monitoring and log collection using **Sysmon** and **Wazuh**.
- To develop custom detection rules aligned with the **MITRE ATT&CK framework**.
- To automate alert triage, threat intelligence enrichment, and risk assessment using **Shuffle SOAR** and **VirusTotal**.
- To streamline security incident management through automated alert creation in **TheHive**.
- To implement analyst-approved endpoint isolation using **Wazuh Active Response**.
- To demonstrate an end-to-end security operations workflow covering detection, investigation, and response.

---

## Architecture

![SOC Automation Lab Hybrid Architecture](diagrams/architecture.png)
***Figure 1:** Architecture of the SOC automation lab, showing the integration of Wazuh, Shuffle SOAR, and TheHive across a Tailscale network*

### Deployment Summary

| Component | Deployment Model | Operating System / Runtime | Key Role |
| --- | --- | --- | --- |
| Windows 10 Endpoint | Local (Oracle VirtualBox, NAT) | Windows 10 Pro `22H2` | Monitored host, Sysmon, Wazuh Agent, quarantine scripts |
| SOC Analyst Endpoint | Local (Personal PC) | Windows 11 (`26H2`) | Dashboard access, incident emails, approval clicks |
| Wazuh Manager | AWS EC2 (`ap-southeast-2`, `m7i-flex.large`, 50 GiB) | Ubuntu `24.04.5` LTS | All-in-one SIEM (Manager, Indexer, Dashboard) |
| TheHive 5 | AWS EC2 (`ap-southeast-2`, `m7i-flex.large`, 50 GiB) | Ubuntu `26.04` LTS | Standalone alert & case management |
| Shuffle SOAR | **SaaS Cloud** (`shuffler.io`) | Shuffle Cloud Runtime | Workflow orchestration |
| VirusTotal API v3 | External SaaS API | HTTPS REST API | File hash reputation enrichment |

---

## Technology Stack

| Category | Technology | Purpose |
|---|---|---|
| Cloud Infrastructure | AWS | Hosts Wazuh and TheHive |
| Operating Systems | Ubuntu Server, Windows 10 Pro | Server and monitored endpoint environments |
| Virtualization | Oracle VirtualBox | Hosts the Windows endpoint VM |
| SIEM & Active Response | Wazuh 4.x | Log collection, threat detection, and response |
| Endpoint Monitoring | Sysmon 15.3 | Detailed endpoint telemetry |
| Case Management | TheHive 5.8.3 | Alert triage and incident investigation |
| SOAR | Shuffle SaaS | Workflow automation and approval-based response |
| Threat Intelligence | VirusTotal API v3 | File hash reputation checks |
| Private Networking | Tailscale | Secure connectivity between lab components |
| Scripting | PowerShell, CMD, Python | Automation, quarantine, and reputation scoring |
| Supporting Services | Cassandra, Elasticsearch, Java | TheHive storage, indexing, and runtime |

---

## How the System Works

1. **Event Generation:** An endpoint event triggers Sysmon process monitoring.
2. **Detection:** Wazuh collects the telemetry, evaluates detection rules, and generates an alert.
3. **Alert Enrichment:** Shuffle receives the alert, extracts the SHA-256 hash, queries VirusTotal, and calculates a reputation score.
4. **Incident Creation:** Shuffle creates an enriched alert in TheHive and notifies the analyst via email.
5. **Approval:** A separate workflow requests analyst approval for endpoint quarantine.
6. **Response:** Upon approval, Shuffle invokes Wazuh Active Response to isolate the endpoint using Windows Firewall, while preserving Wazuh Manager connectivity.

See [`workflow/README.md`](workflow/README.md) and [`workflow/test-drill.md`](workflow/test-drill.md) for the operational walkthrough and Mimikatz test.

---

## Challenges and Lessons Learned

- **Dependency Management:** Resolved version compatibility and memory issues while deploying TheHive.
- **TLS Configuration:** Configured Elasticsearch certificates and truststores for secure connectivity.
- **Log Archiving:** Learned to configure Wazuh archives and Filebeat separately for raw event indexing.
- **Outdated Shuffle TheHive App:** The built-in Shuffle integration failed against TheHive `5.8.3`'s API schema. Forking the app (`TheHive Fork`) and editing the `POST /api/v1/alert` JSON body (including Liquid newline escaping for Markdown descriptions) resolved the issue.
- **Token Management:** Handled short-lived Wazuh API tokens within automated workflows.
- **Networking Trade-off:** Balancing cloud (Shuffle SaaS) vs. private networking (Tailscale) requires careful security group management.
- **Response Safety:** Implemented human approval to prevent unintended endpoint isolation.

---

## Repository Structure

```text
SOC-Automation-Lab/
├── README.md                          # Project landing page
├── build/                             # 13 step-by-step build guides + preserved scripts
│   ├── 01-aws-infrastructure/
│   ├── 02-windows-endpoint/
│   ├── 03-tailscale-network/
│   ├── 04-wazuh-deployment/
│   ├── 05-sysmon-integration/scripts/
│   ├── 06-thehive-deployment/
│   ├── 07-wazuh-archives-and-detection/
│   ├── 08-shuffle-integration/
│   ├── 09-virustotal-enrichment/
│   ├── 10-thehive-integration/
│   ├── 11-email-notifications/
│   ├── 12-endpoint-response/scripts/
│   └── 13-analyst-approval-workflow/
├── diagrams/                          # Architecture, workflow
├── evidence/                          # Verified screenshots 
├── workflow/                          # End-to-end pipeline guide & Mimikatz test drill
└── simulations/                       # Attack simulation index & test write-ups
```

---

## Future Improvements

These items are **planned** and have **not** been implemented yet:

- **Self-host Shuffle on AWS inside the Tailscale tailnet** to remove public inbound exposure on ports `9000` and `55000`.
- **Separate AWS security groups** for Wazuh Manager and TheHive following least privilege / defense in depth.
- **Additional attack simulations & investigation reports** (linked from [`simulations/README.md`](simulations/README.md)).

---

## References

- **myDFIR:** [SOC Automation Lab YouTube Series](https://youtube.com/playlist?list=PLGrcVHQv6mp-L8NKN4NmxKtu3VWSaWMfb), used as the primary build reference.
- **Official Documentation:** Wazuh, TheHive, Shuffle, Sysmon, AWS, and Elasticsearch.
- **Security Resources:** VirusTotal, MITRE ATT&CK, and NIST SP 800-61.
- **AI Assistance:** ChatGPT and Gemini for troubleshooting and configuration guidance.
