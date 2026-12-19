![Microsoft Sentinel Project](assets/thumbnail.png)

# Project 20 — Microsoft Sentinel SIEM Deployment & Incident Investigation

**Status: Completed — December 14, 2026 | Region: East US 2**

## Overview

This Azure cloud engineering lab implements and validates a small operational security monitoring environment. The goal was not merely to deploy a SIEM, but to collect telemetry, detect controlled test activity, investigate alerts, restore monitoring after a simulated failure, and remove the infrastructure.

**Results:** All five planned operational test paths completed; three scheduled detection rules produced alerts and incidents; five incidents were investigated and closed. Infrastructure teardown was completed as reported at lab closeout.

**Operational procedure:** [NSG change incident triage runbook](docs/runbook.md)

## Architecture

- Terraform-managed Azure resource group and Log Analytics workspace with Microsoft Sentinel.
- Virtual network, two subnets, workload NSG, Linux VM and NAT Gateway.
- Azure Monitor Agent and data collection rule targeting Linux authentication facilities (auth and authpriv).
- Subscription-level Administrative Activity Log export to Log Analytics.
- Microsoft Defender portal integration for incident investigation.

```text
Linux VM → Azure Monitor Agent / DCR → Syslog ──────┐
Azure Resource Manager → diagnostic settings → AzureActivity ─┤
                                                    ↓
                                      Log Analytics / Sentinel
                                                    ↓
                                  Scheduled analytics → alerts
                                                    ↓
                                     Defender XDR incidents
```

## Operational validation

| Test | Outcome | Evidence |
|---|---|---|
| Log ingestion | Passed | Syslog connector showed 28 records during validation; AzureActivity later returned 189 records in a 24-hour query |
| Repeated Linux authentication failures | Passed | Scheduled alert and incident 1 generated; investigation documented and incident closed |
| Network segmentation | Passed | Network Watcher allow/deny checks reported complete |
| Azure resource modification detection | Passed | Successful ARM deployment and workload NSG changes generated alerts and incidents; temporary NSG rule removed |
| Monitoring break/fix | Passed | Monitoring interruption and recovery tests reported complete |

## Detection and incident lifecycle

| Detection | Severity | Incident numbers | Final observed status |
|---|---|---|---|
| Repeated SSH authentication failures | Low | 1 | Closed |
| Successful ARM deployment | Low | 2, 3 | Closed |
| NSG rule change | Low | 4, 5 | Closed |

The management-plane rules were configured to run every 15 minutes, look back one hour, and alert when query results exceeded zero. An ingestion-time filter limited matches to recently ingested records. Incident creation was enabled and suppression disabled for the NSG rule.

The NSG investigation confirmed the authorized temporary rule write and subsequent removal. ARM investigations showed correlated successful deployment events from the lab organizational identity; the exact deployment name was not available in the exported results. Related records must not be counted as independent deployments solely because multiple rows exist.

Alerts were classified as informational, expected activity / security testing, with comments recording the authorization and test purpose. Incident closure was observed individually; the Defender incident list did not reliably display the records, so direct incident links returned by the Sentinel REST API were used.

## Lab evidence — screenshots and exported logs

Screenshots are grouped by operational purpose rather than upload order. Intermediate incident states are preserved to show the investigation lifecycle; timestamps in Log Analytics are UTC.

### 1. Onboarding and telemetry configuration

**Azure CLI provider registration and identity-context checks**

![Azure CLI provider registration and identity-context checks](Screenshots%20P20/Screenshot%202026-12-14%20153519.png)

**Sentinel workspace connected to Microsoft Defender**

![Sentinel workspace connected to Microsoft Defender](Screenshots%20P20/Screenshot%202026-12-14%20194025.png)

**Syslog via AMA connected — 28 records and Linux authentication DCR**

![Syslog via AMA connected — 28 records and Linux authentication DCR](Screenshots%20P20/Screenshot%202026-12-14%20164316.png)

### 2. Azure Activity ingestion troubleshooting and recovery

**Initial AzureActivity query returned no records over 24 hours**

![Initial AzureActivity query returned no records over 24 hours](Screenshots%20P20/Screenshot%202026-12-14%20171151.png)

**Targeted two-hour query also returned no records**

![Targeted two-hour query also returned no records](Screenshots%20P20/Screenshot%202026-12-14%20171354.png)

**Query history documents repeated zero-result checks**

![Query history documents repeated zero-result checks](Screenshots%20P20/Screenshot%202026-12-14%20195854.png)

**Recovery validated — 189 AzureActivity records in 24 hours**

![Recovery validated — 189 AzureActivity records in 24 hours](Screenshots%20P20/Screenshot%202026-12-14%20200508.png)

### 3. Detection rules and management-plane testing

**Three enabled low-severity scheduled analytics rules**

![Three enabled low-severity scheduled analytics rules](Screenshots%20P20/Screenshot%202026-12-14%20194212.png)

**NSG write event captured with Start, Accept and Success states**

![NSG write event captured with Start, Accept and Success states](Screenshots%20P20/Screenshot%202026-12-14%20202331.png)

**NSG detection query returned two matching records**

![NSG detection query returned two matching records](Screenshots%20P20/Screenshot%202026-12-14%20203033.png)

**SecurityAlert query confirms alerts for all three detection types**

![SecurityAlert query confirms alerts for all three detection types](Screenshots%20P20/Screenshot%202026-12-14%20203751.png)

**SecurityIncident query shows four incidents at an intermediate checkpoint**

![SecurityIncident query shows four incidents at an intermediate checkpoint](Screenshots%20P20/Screenshot%202026-12-14%20204008.png)

**Azure CLI and Sentinel REST API enumerate all five incidents despite portal visibility issues**

![Azure CLI and Sentinel REST API enumerate all five incidents despite portal visibility issues](Screenshots%20P20/Screenshot%202026-12-14%20204811.png)

### 4. Incident investigation and closure

**NSG incident 5 before investigation and resolution**

![NSG incident 5 before investigation and resolution](Screenshots%20P20/Screenshot%202026-12-14%20205057.png)

**NSG alert details and two related query results**

![NSG alert details and two related query results](Screenshots%20P20/Screenshot%202026-12-14%20205413.png)

**NSG incident 5 closed with alert resolved**

![NSG incident 5 closed with alert resolved](Screenshots%20P20/Screenshot%202026-12-14%20210139.png)

**NSG incident 4 closed**

![NSG incident 4 closed](Screenshots%20P20/Screenshot%202026-12-14%20211224.png)

**ARM deployment incident 3 closed**

![ARM deployment incident 3 closed](Screenshots%20P20/Screenshot%202026-12-14%20212048.png)

**ARM deployment incident 2 closed with alert shown as resolved**

![ARM deployment incident 2 closed with alert shown as resolved](Screenshots%20P20/Screenshot%202026-12-14%20212854.png)

### 5. Exported query evidence

| CSV export | Contents verified |
|---|---|
| [P20-AzureActivity-Sample.csv](P20-AzureActivity-Sample.csv) | 50 AzureActivity rows, including deployment and Sentinel content operations |
| [P20-Syslog-Linux-Authentication.csv](P20-Syslog-Linux-Authentication.csv) | 20 Syslog rows (Linux authentication telemetry) |
| [P20-ARM-Incident-Correlated-Events.csv](P20-ARM-Incident-Correlated-Events.csv) | 32 correlated event rows from the ARM-labelled investigation export; operation names absent and resource IDs blank |

The original NSG-labelled CSV was byte-identical to the ARM-labelled export and has been removed from the current tree. The original export bytes are preserved under descriptive filenames; the separate NSG CSV cannot be recovered from the deleted environment. The NSG screenshots above provide direct evidence of rule-change detection. CSV rows are samples, not total event counts or counts of unique deployments. Review exported resource identifiers and log fields for sensitive information before redistribution.

## Troubleshooting highlights

1. **Sentinel onboarding:** Repeated unauthorized and missing identity-claim errors occurred despite successful workspace provisioning. Validated provider registration, subscription context, RBAC and resource accessibility; reproduced the failure with REST. A native Entra organizational identity successfully accessed Defender and enabled Sentinel. Terraform state was reconciled.
2. **Azure Activity ingestion:** Subscription diagnostic settings were correct, workspace ingestion was enabled, no daily cap or legacy log profile was present, yet queries returned zero records beyond the startup window. Installed the missing Azure Activity solution in Content Hub; ingestion subsequently recovered to 189 records in the preceding 24 hours. The exact cause of the delay was not independently established.
3. **Incident visibility:** Verified automatic alert and incident creation using KQL and the REST API despite empty Defender list views. Retrieved direct provider incident URLs and used them to inspect and resolve alerts in Defender.

See [Troubleshooting report](TROUBLESHOOTING.md) for commands, findings, remediation and limitations.

## FinOps and teardown

The original minimal ARM-only lab estimate is not representative of the expanded environment with a running Linux VM, NAT Gateway, storage and public IP. Measured usage and cost-saving options were recorded locally, but Azure did not provide a reliable actual charge total during the session. No final charge is claimed.

Terraform teardown was reported complete. Independent post-destroy inventory and temporary role cleanup outputs have not been supplied for this repository update. See [FinOps notes](FINOPS.md).

## Repository scope and reproducibility

The currently published [Terraform configuration](main.tf) is the original minimal workspace/onboarding baseline, not the complete expanded lab configuration used during execution. It is retained for reference; do not assume it reproduces all components described above.

- [ARM deployment detection query](azure-deployment.kql)
- [NSG modification detection query](nsg-change.kql)
- [Validation queries](validation.kql)
- [Empty ARM test template](test-deployment.json)
- [Troubleshooting report](TROUBLESHOOTING.md)
- [FinOps notes](FINOPS.md)

The expanded local Terraform configuration has not been uploaded. The repository now includes 19 screenshots and three distinct CSV exports, indexed in the lab evidence section above. Network segmentation, monitoring break/fix and teardown remain reported outcomes rather than independently verified by the uploaded screenshots. Never publish Terraform state, access tokens, credentials or unredacted identity/network details.

## Skills demonstrated

Azure administration, Terraform and state reconciliation, Microsoft Entra ID, Azure RBAC, Microsoft Sentinel, Azure Monitor, Log Analytics, KQL, Linux authentication monitoring, NSGs, Network Watcher, REST APIs, PowerShell, incident investigation, operational troubleshooting and FinOps.
