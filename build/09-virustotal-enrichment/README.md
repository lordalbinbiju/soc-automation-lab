[← Shuffle Integration](../08-shuffle-integration/README.md) · [Index](../../README.md) · [Next: TheHive Integration →](../10-thehive-integration/README.md)

# 09 — VirusTotal Threat Intelligence Enrichment

## Objective

To enrich Wazuh alerts using VirusTotal API v3 by querying executable SHA-256 hashes and generating a detection summary for downstream notifications and incident management.

## Prerequisites

- SHA-256 extraction configured in Shuffle ([Stage 08](../08-shuffle-integration/README.md)).
- VirusTotal API key.

## Implementation

### 1. Verify the File Hash

Look up the extracted Mimikatz SHA-256 hash on [VirusTotal](https://www.virustotal.com/) to inspect its detection results and reputation.

### 2. Configure VirusTotal Authentication

1. Add the **VirusTotal v3** app to the Shuffle workflow.
2. Create an authentication profile using the VirusTotal API key.
3. Connect the profile to the VirusTotal action.

### 3. Retrieve the File Report

Add the **GET Get a hash report** action and configure:

| Parameter | Value |
|---|---|
| ID | `$parse_sha256_hash.group_0.#` |

This queries the VirusTotal API v3 file report endpoint using the extracted SHA-256 hash.

### 4. Calculate the Detection Summary

Add a Shuffle Python execution node named `VirusTotal score` after the hash report action.

Use the API response's `body.data.attributes.last_analysis_stats` field to calculate:

- **Malicious:** Number of engines identifying the file as malicious.
- **Total:** Sum of the reported analysis categories.

The resulting summary is passed to downstream workflow actions.
```python
import json

# Receive VirusTotal output
virustotal_hash_report = json.loads(r'''$virustotal_hash_report''')

# Extract analysis statistics
stats = virustotal_hash_report[0]["body"]["data"]["attributes"]["last_analysis_stats"]

# Calculate total
total = sum(stats.values())

# Return results
print(json.dumps({
    "total": total,
    "malicious": stats["malicious"],
    "suspicious": stats["suspicious"],
    "harmless": stats["harmless"],
    "undetected": stats["undetected"]
}))
```

## Verification

- Confirm that the VirusTotal API returns HTTP `200`.
- Verify that the response contains `last_analysis_stats`.
- Confirm that the scoring node produces `65 / 73`.

**Observed analysis results:**

| Detection Category | Count |
|---|---:|
| Malicious | 65 |
| Undetected | 4 |
| Type unsupported | 4 |
| Other categories | 0 |
| **Total** | **73** |

**Score discrepancy:** The VirusTotal web interface displays `65 / 69`, excluding four unsupported engines. The workflow sums all reported categories, producing `65 / 73`.

## Evidence

![VirusTotal Mimikatz Web Report](../../evidence/08-virustotal/virustotal-mimikatz-web-report.png)

*VirusTotal file report showing 65 detections.*

![Shuffle VirusTotal Authentication](../../evidence/08-virustotal/shuffle-virustotal-auth-setup.png)

*VirusTotal API authentication in Shuffle.*

![Shuffle VirusTotal Hash Configuration](../../evidence/08-virustotal/shuffle-virustotal-hash-config.png)

*Configuring the hash report lookup.*

![Shuffle VirusTotal API Response](../../evidence/08-virustotal/shuffle-virustotal-api-response.png)

*Successful API response.*

![Shuffle VirusTotal Analysis Statistics](../../evidence/08-virustotal/shuffle-virustotal-analysis-stats.png)

*VirusTotal analysis statistics used for enrichment.*


## References

- [VirusTotal API v3 — Get File Report](https://docs.virustotal.com/reference/files)
- [VirusTotal API v3 Overview](https://docs.virustotal.com/reference/overview)
- [Shuffle Documentation](https://shuffler.io/docs/about)