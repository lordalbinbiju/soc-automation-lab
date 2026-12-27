[← Sysmon Integration](../05-sysmon-integration/README.md) · [Index](../../README.md) · [Next: Wazuh Archives & Detection →](../07-wazuh-archives-and-detection/README.md)

# 06 — TheHive Deployment

## Objective

To deploy a standalone TheHive 5 instance on AWS EC2 for centralized security alert management, triage, and incident case handling.

## Implementation

### 1. Install Dependencies

Install the required dependencies on the dedicated `thehive` EC2 instance:

| Component | Version |
|---|---|
| Java (Amazon Corretto) | 11.0.33.1 |
| Apache Cassandra | 4.1.12 |
| Elasticsearch | 9.5.5 |
| TheHive | 5.8.3 |

### 2. Configure Database and Search Services

1. Install and configure Apache Cassandra as TheHive's primary database.
2. Install Elasticsearch for indexing and searching alerts and cases.
3. Enable Elasticsearch authentication and TLS.
4. Create dedicated credentials for TheHive to access both services.
5. Verify that Cassandra and Elasticsearch services are running.

### 3. Install TheHive

1. Download the TheHive 5.8.3 Debian package from the official repository.
2. Verify the package integrity using its SHA-256 checksum and GPG signature.
3. Install TheHive and configure its database and Elasticsearch connections in `/etc/thehive/application.conf`.
4. Configure the JVM memory allocation.
5. Start the TheHive service and verify that it is running.

### 4. Initial Setup

1. Access TheHive at `http://thehive:9000` over Tailscale.
2. Log in using the default administrator credentials and change the password.
3. Activate the TheHive Community Edition license.
4. Create the organisation `SOC-lab`.
5. Create the `SOC Analyst` user with the Analyst profile.


## Verification

- Confirm that Cassandra, Elasticsearch, and TheHive services are running.
- Verify successful access to the TheHive web interface over Tailscale.
- Confirm that the Community Edition license is active.
- Verify the creation of the `SOC-lab` organisation and `SOC Analyst` account.

## Evidence

![TheHive Architecture Reference](../../evidence/06-thehive/thehive-architecture-reference.png)

*TheHive architecture and supporting components. Understanding this is crucial for the installation.*

![Java 11 Corretto Version](../../evidence/06-thehive/java-11-corretto-version.png)

*Java 11 installation verification.*

![Cassandra 4.1.12 Running](../../evidence/06-thehive/cassandra-4-1-12-running.png)

*Apache Cassandra installation and service verification.*

![Elasticsearch Service Running](../../evidence/06-thehive/elasticsearch-service-running.png)

*Elasticsearch service running successfully.*

![TheHive Checksum and GPG Verification](../../evidence/06-thehive/thehive-sha256-gpg-verification.png)

*TheHive package integrity verification.*

![TheHive Database and Index Config](../../evidence/06-thehive/thehive-db-and-index-config.png)

*TheHive database and Elasticsearch configuration.*

![TheHive Service Running](../../evidence/06-thehive/thehive-service-running.png)

*TheHive service running successfully.*

![TheHive Login Page](../../evidence/06-thehive/thehive-login-page.png)

*TheHive web interface accessible over Tailscale.*

![TheHive Community License Active](../../evidence/06-thehive/thehive-community-license-active.png)

*Community Edition license activation.*

![TheHive SOC-lab Organisation Created](../../evidence/06-thehive/thehive-soc-lab-org-created.png)

*Creation of the SOC-lab organisation.*

![TheHive SOC Analyst User](../../evidence/06-thehive/thehive-soc-analyst-user.png)

*SOC Analyst account creation.*

## Challenges and Notes

- **Dependency Compatibility:** Matching Java, Cassandra, Elasticsearch, and TheHive versions is essential for successful deployment.
- **Elasticsearch Security:** Enabling authentication and TLS requires configuring a trusted certificate store for TheHive.
- **Resource Management:** Running all three supporting services on a single EC2 instance requires careful memory allocation.
- **HTTP Access:** TheHive uses HTTP on port `9000`. Tailscale encrypts traffic within the private network, but public access for Shuffle SaaS requires additional transport security. A TLS reverse proxy is planned as a future improvement.

## References

- [TheHive 5 Installation Guide](https://docs.strangebee.com/thehive/installation/step-by-step-guide/)
- [Apache Cassandra Documentation](https://cassandra.apache.org/doc/latest/configuration/)
- [Elasticsearch Security Configuration](https://www.elastic.co/guide/en/elasticsearch/reference/current/security-settings.html)
- [Amazon Corretto 11](https://aws.amazon.com/corretto/)
