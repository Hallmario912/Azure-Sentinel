# Project 20 — Microsoft Sentinel SIEM Deployment & Incident Investigation

**Status: Completed — December 14, 2026 | Region: East US 2**

## Overview

This Azure cloud engineering lab implements and validates a small operational security monitoring environment. The goal was not merely to deploy a SIEM, but to collect telemetry, detect controlled test activity, investigate alerts, restore monitoring after a simulated failure, and remove the infrastructure.

**Results:** All five planned operational test paths completed; three scheduled detection rules produced alerts and incidents; five incidents were investigated and closed. Infrastructure teardown was completed as reported at lab closeout.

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

The full local Terraform configuration, sanitized screenshots and exported log evidence have not been uploaded by this documentation update. Never publish Terraform state, access tokens, credentials or unredacted identity/network details.

## Skills demonstrated

Azure administration, Terraform and state reconciliation, Microsoft Entra ID, Azure RBAC, Microsoft Sentinel, Azure Monitor, Log Analytics, KQL, Linux authentication monitoring, NSGs, Network Watcher, REST APIs, PowerShell, incident investigation, operational troubleshooting and FinOps.
