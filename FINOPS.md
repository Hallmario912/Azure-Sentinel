# Project 20 — FinOps and lifecycle

The initial $0 estimate applied to a minimal ARM-only lab, not the expanded deployment. The actual environment added a Linux VM, managed disk, NAT Gateway and public IP; these can accrue charges independently of Sentinel's trial.

| Cost driver | Control |
|---|---|
| VM compute | Short-lived workload; destroy after testing |
| NAT Gateway and public IP | Avoid unnecessary idle runtime; remove during teardown |
| Managed disk | Remove with the lab; verify no orphaned disks |
| Log Analytics / Sentinel | Targeted auth/authpriv collection, limited test volume and applicable trial allowance |
| Azure Activity | Administrative category only for the required management-plane tests |
| Troubleshooting | Reuse existing infrastructure instead of recreating workspaces or purchasing unnecessary licenses |

The workspace showed no configured daily ingestion cap. A 24-hour AzureActivity query returned 189 records; this is a record count, not a billable-byte measurement. The Syslog connector showed 28 records during an earlier validation. Neither count establishes actual charges.

Measured usage and cost-saving options were recorded locally, but a reliable actual charge total was not returned during the session. No final charge is asserted. Check Azure Cost Management once billing data becomes available, distinguishing actual charges, credits and estimates.

Teardown was reported complete by the operator. A final independent inventory was not supplied for this update. Verify the lab resource group, subscription diagnostic setting targeting the lab, and any remaining policy assignments or temporary elevated roles. Preserve local evidence and avoid deleting unrelated project resources or accounts.
