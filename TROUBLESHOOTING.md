# Project 20 — Operational troubleshooting report

## Troubleshooting journey at a glance

The following diagnostic checkpoints distinguish individual problems and attempted fixes within the three incident groups. A successful prerequisite check is not necessarily a successful remediation. The lab was completed on December 14, 2026 (local time).

| Checkpoint | Symptom or question | Diagnostic action | Result / disposition |
|---|---|---|---|
| 01 | Sentinel onboarding failed | Examined failed Update Onboarding States events | Six Unauthorized, three InvalidAuthenticationToken and one UnsupportedMediaType response in the diagnostic sample |
| 02 | Subscription or tenant mismatch suspected | Checked active Azure subscription and tenant | Enabled subscription and matching context |
| 03 | Missing resource provider suspected | Checked SecurityInsights and OperationalInsights registration | Both registered |
| 04 | Identity or RBAC issue suspected | Checked Entra user object, Owner role and workspace read access | Azure access worked; onboarding still failed |
| 05 | Incorrect resource group in diagnostic instructions | Enumerated Log Analytics workspaces | Corrected reference to rg-p20-sentinel; original failed onboarding operations had targeted the correct workspace |
| 06 | Sentinel onboarding state unclear | Queried onboarding endpoint with REST GET | HTTP 404; Sentinel not enabled |
| 07 | REST onboarding PUT failed | Examined request format | HTTP 415 UnsupportedMediaType |
| 08 | Request serialization suspected | Used explicit JSON content type and body file | HTTP 415 eliminated; original authentication claim error persisted |
| 09 | Defender rejected personal account | Tested sign-in, Security Administrator assignment and private browser session | AADSTS500200 persisted |
| 10 | Identity path remained blocked | Used native cloud-only Entra organizational account | Defender access and Sentinel onboarding succeeded |
| 11 | Portal changes and Terraform state needed alignment | Reconciled state and reviewed plan | No-change plan reported |
| 12 | Organizational identity could not see SIEM workspace | Reviewed subscription authorization, temporarily assigned Owner and refreshed session | Workspace appeared Connected and Primary; use least privilege outside the lab |
| 13 | Uncertain Linux telemetry ingestion | Checked Syslog via AMA and authentication DCR | Connector showed 28 records |
| 14 | AzureActivity returned no data | Tested 24-hour and targeted two-hour KQL queries; reviewed query history | Repeated zero-result checks |
| 15 | Diagnostic export possibly misconfigured | Checked Administrative category, destination and successful diagnostic-setting write | Correct destination and successful write confirmed |
| 16 | Workspace ingestion possibly blocked | Checked provisioning, ingestion/query access, daily cap and legacy log profiles | No blocking setting identified |
| 17 | Azure Activity solution missing | Installed solution from Content Hub and checked connector | Connector became active; ingestion subsequently recovered |
| 18 | Recovery needed measurable verification | Ran fresh AzureActivity sample and explicit 24-hour count | 50-row sample and 189 total records at that checkpoint |
| 19 | NSG detection effectiveness uncertain | Queried workload rule write/delete operations and successful status | NSG write captured; detection query returned two matching records |
| 20 | Scheduled rule execution not visible | Checked three enabled analytics rules, scheduling and incident creation settings | Rules enabled; run-history view did not establish execution |
| 21 | Defender incident list appeared empty | Queried SecurityAlert and SecurityIncident tables | Alerts and incidents existed despite empty list views |
| 22 | REST incident request rejected | Corrected URI construction following MissingApiVersionParameter | Full URI with API version worked |
| 23 | Individual incident lookup failed | Corrected mistyped incident GUID | Individual incident resource retrieved |
| 24 | Incident list still unreliable | Enumerated incidents through Sentinel REST and retrieved providerIncidentUrl | Five incidents found; direct Defender incident links worked |
| 25 | Authorized test alerts required disposition | Investigated related records, classified expected activity and resolved alerts | Five incident closures documented |
| 26 | Expanded lab cost and cleanup required documentation | Recorded FinOps limitations and reported teardown | Actual billed total and independent post-destroy inventory unavailable |

## Visual evidence of the diagnostic process

The screenshots below are linked to their original uploaded files. The [README evidence section](README.md#lab-evidence--screenshots-and-exported-logs) contains the full embedded gallery.

| Diagnostic evidence | Screenshot |
|---|---|
| Provider registration and identity checks | [CLI checks](Screenshots%20P20/Screenshot%202026-12-14%20153519.png) |
| Syslog ingestion confirmed | [28 records and DCR](Screenshots%20P20/Screenshot%202026-12-14%20164316.png) |
| AzureActivity initial failure | [24-hour query](Screenshots%20P20/Screenshot%202026-12-14%20171151.png), [two-hour query](Screenshots%20P20/Screenshot%202026-12-14%20171354.png) |
| Persistent ingestion failure | [Query history](Screenshots%20P20/Screenshot%202026-12-14%20195854.png) |
| Successful onboarding | [Connected workspace](Screenshots%20P20/Screenshot%202026-12-14%20194025.png) |
| Recovery verification | [189 records](Screenshots%20P20/Screenshot%202026-12-14%20200508.png) |
| Detection configuration and query testing | [Enabled rules](Screenshots%20P20/Screenshot%202026-12-14%20194212.png), [NSG activity](Screenshots%20P20/Screenshot%202026-12-14%20202331.png), [two matches](Screenshots%20P20/Screenshot%202026-12-14%20203033.png) |
| Independent alert and incident verification | [SecurityAlert](Screenshots%20P20/Screenshot%202026-12-14%20203751.png), [SecurityIncident](Screenshots%20P20/Screenshot%202026-12-14%20204008.png), [REST enumeration](Screenshots%20P20/Screenshot%202026-12-14%20204811.png) |
| Investigation and resolution | [Incident 5 before](Screenshots%20P20/Screenshot%202026-12-14%20205057.png), [related events](Screenshots%20P20/Screenshot%202026-12-14%20205413.png), [incident 5 closed](Screenshots%20P20/Screenshot%202026-12-14%20210139.png), [incident 4 closed](Screenshots%20P20/Screenshot%202026-12-14%20211224.png), [incident 3 closed](Screenshots%20P20/Screenshot%202026-12-14%20212048.png), [incident 2 closed](Screenshots%20P20/Screenshot%202026-12-14%20212854.png) |

The detailed incident narratives below preserve the commands, unsuccessful attempts and qualifications. These checkpoints are a reconstruction from the documented lab record, not 26 independent failures. Network segmentation and monitoring interruption/recovery were reported as completed; detailed step-by-step outputs for those tests are not present in the published evidence and are not reconstructed from speculation.

## Incident 1: Sentinel onboarding and identity

Log Analytics was provisioned successfully, but Sentinel onboarding repeatedly failed. Activity Log showed six Unauthorized responses, three BadRequest responses containing InvalidAuthenticationToken (missing puid, altsecid or oid claims), and one UnsupportedMediaType response in the ten-event diagnostic sample. The failing token itself was not inspected.

Verified the subscription was enabled, tenant context matched, both Microsoft.SecurityInsights and Microsoft.OperationalInsights were registered, an Entra user object existed, and workspace read access succeeded. Owner permissions were observed. Copilot referenced an incorrect resource group; discovery established rg-p20-sentinel as the actual group. The expanded Activity Log confirmed the original onboarding requests had targeted the correct workspace, making the incorrect reference a separate diagnostic issue.

```powershell
az monitor activity-log list --status Failed --offset 4h --query "[?operationName.localizedValue=='Update Onboarding States'].{Time:eventTimestamp,Status:subStatus.localizedValue,Details:properties.statusMessage}" -o json
az provider show --namespace Microsoft.SecurityInsights --query registrationState -o tsv
az provider show --namespace Microsoft.OperationalInsights --query registrationState -o tsv
az monitor log-analytics workspace list --query "[].{Name:name,ResourceGroup:resourceGroup,State:provisioningState}" -o table
```

Direct REST GET returned 404 (Sentinel not enabled). An initial PUT returned 415. Explicit JSON content type and a temporary body file eliminated the 415, but the original token error recurred.

```powershell
$ws = "<lab-workspace-name>"
$id = az monitor log-analytics workspace show -g rg-p20-sentinel -n $ws --query id -o tsv
$uri = "https://management.azure.com$id/providers/Microsoft.SecurityInsights/onboardingStates/default?api-version=2025-09-01"
az rest --method get --url $uri
$bodyFile = Join-Path $env:TEMP "sentinel-onboarding.json"
'{"properties":{"customerManagedKey":false}}' | Set-Content -Path $bodyFile -Encoding ascii
az rest --method put --url $uri --headers "Content-Type=application/json" --body "@$bodyFile"
```

The personal Microsoft account could access Azure but Defender rejected its sign-in (AADSTS500200), including in a private browser session after assignment of Security Administrator. A native cloud-only Entra organizational account successfully signed into Defender and enabled Sentinel on the original workspace. Terraform state was reconciled and a no-change plan reported. This supports an identity-path explanation; the exact failing internal token exchange was not established.

Later the organizational account could not see the SIEM workspace. After subscription-level Owner assignment and session refresh, the workspace appeared as Connected and Primary. This was a separate Azure authorization issue. Owner is broader than necessary for routine investigations; use least privilege and remove temporary elevation after testing.

## Incident 2: Azure Activity ingestion

Linux authentication logs were flowing, but AzureActivity queries returned zero records even beyond the initial 90-minute window. The subscription-level diagnostic setting had Administrative enabled and targeted the correct workspace. Workspace provisioning succeeded, public ingestion/query were enabled, dailyQuotaGb was -1, and no legacy log profiles existed. Activity Log showed a successful diagnostic setting write at 21:22:57 UTC.

```powershell
az monitor diagnostic-settings subscription list -o json
az monitor log-profiles list -o json
az monitor log-analytics workspace show -g rg-p20-sentinel -n $ws --query "{State:provisioningState,PublicIngestion:publicNetworkAccessForIngestion,DailyQuota:workspaceCapping}" -o json
az monitor activity-log list --offset 24h --max-events 1000 --query "[?contains(to_string(resourceId), 'diagnosticSettings')].{Time:eventTimestamp,Operation:operationName.value,Status:status.value}" -o table
```

The Azure Activity solution was missing from Content Hub. Installed it, confirmed its connector displayed Connected and an active ingestion graph, then verified fresh query results. Query history showed repeated zero-result checks followed by a 50-row sample; a subsequent explicit 24-hour count returned 189 records. No duplicate diagnostic setting was required. The exact root cause of the export delay was not isolated; installation preceded recovery but does not prove causation.

```kusto
AzureActivity
| where TimeGenerated > ago(24h)
| count
```

## Incident 3: Alert and incident visibility

Defender's list views initially showed no incidents or alerts, and rule-run history was empty. The NSG query itself returned two matching records. The scheduled rule used a 15-minute frequency, one-hour lookback, threshold greater than zero, suppression off and incident creation enabled. Instead of repeatedly refreshing or changing working rules, queried SecurityAlert and SecurityIncident directly (see validation.kql).

Scheduled alerts were confirmed for all three rules, and REST subsequently returned five incidents. Retrieved the individual incident resource and its additionalData.providerIncidentUrl to navigate directly to Defender.

```powershell
$base = "https://management.azure.com$id/providers/Microsoft.SecurityInsights/incidents"
$api = "2025-09-01"
az rest --method get --url "${base}?api-version=$api" --query "value[].{Number:properties.incidentNumber,ID:name,Title:properties.title,Status:properties.status}" -o table
$incidentId = "<incident-guid>"
$incident = az rest --method get --url "$base/${incidentId}?api-version=$api" -o json | ConvertFrom-Json
Start-Process $incident.properties.additionalData.providerIncidentUrl
```

An earlier URI construction produced MissingApiVersionParameter; rebuilding the full URL fixed it. A separate mistyped incident GUID was corrected. Direct links worked despite empty list views; the underlying list visibility issue was not established.

## Investigation and resolution

- Incident 1: repeated Linux SSH authentication failures; closed.
- Incidents 4 and 5: successful workload NSG rule changes; authorized temporary rule creation/removal reviewed. Rule was removed to restore the original configuration.
- Incidents 2 and 3: successful ARM deployment activity from the lab organizational identity. The original ARM and NSG-labelled CSVs were byte-identical 32-row exports. The redundant NSG copy was removed; the retained [correlated-event export](P20-ARM-Incident-Correlated-Events.csv) does not include operation names or populated resource IDs. Correlated rows must not be counted as separate deployments; exact deployment name remains unverified. The NSG screenshots provide separate rule-change evidence.
- Alerts for the remaining four incidents were classified as informational, expected activity / security testing, annotated and resolved. Individual incident pages subsequently showed closure.

## Lessons learned

Distinguish authentication from resource authorization, connector installation from actual ingestion, matching KQL from scheduled alert execution, and incident existence from portal visibility. Use read-only diagnostics before changing configuration; preserve correlation IDs privately for support; avoid publishing raw credentials or personal identifiers. All five planned tests were reported complete and teardown was subsequently reported complete. Final billing and independently verified post-destroy inventory were unavailable at documentation time.
