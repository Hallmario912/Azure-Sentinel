# Project 20 — Operational troubleshooting report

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
- Incidents 2 and 3: successful ARM deployment activity from the lab organizational identity. Exported results showed 32 correlated rows per investigation, not necessarily 32 separate deployments. Resource ID was unpopulated in the exports; exact deployment name unverified.
- Alerts for the remaining four incidents were classified as informational, expected activity / security testing, annotated and resolved. Individual incident pages subsequently showed closure.

## Lessons learned

Distinguish authentication from resource authorization, connector installation from actual ingestion, matching KQL from scheduled alert execution, and incident existence from portal visibility. Use read-only diagnostics before changing configuration; preserve correlation IDs privately for support; avoid publishing raw credentials or personal identifiers. All five planned tests were reported complete and teardown was subsequently reported complete. Final billing and independently verified post-destroy inventory were unavailable at documentation time.
