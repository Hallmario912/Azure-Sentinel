# Azure Sentinel Lab

Build a Microsoft Sentinel lab that turns a successful Azure Resource Manager deployment into a low-severity incident. The test deployment writes an Azure Activity event without provisioning resources. The exercise finishes when you can trace the incident back to the actor, deployment, and Azure Activity event.

This lab uses the existing [GitHub repository](https://github.com/Hallmario912/Azure-Sentinel-Lap).

## Cost estimate and approval

**Estimated Azure cost for the first month and subsequent months at this scope is $0 USD.** The estimate assumes East US 2, pay-as-you-go pricing, a dedicated workspace, and Azure Activity as the sole data source. Pricing was reviewed December 14, 2026. The estimate does not rely on the Sentinel free trial.

| Item | Lab usage | Estimated cost |
| --- | --- | --- |
| Microsoft Sentinel and Log Analytics | Azure Activity is the only connector. Microsoft lists the `AzureActivity` table as free for Sentinel and Log Analytics ingestion. | $0 |
| Analytics retention | Terraform sets 30 days. Microsoft includes up to 90 days of Analytics Logs retention for Sentinel workspaces. | $0 |
| Detection and triage | One Sentinel scheduled analytics rule runs against `AzureActivity`. The test template has no resources. The Sentinel experience in the Defender portal requires no separate Defender XDR or E5 license. | $0 additional |

[Microsoft Sentinel billing](https://learn.microsoft.com/en-us/azure/sentinel/billing) · [Azure Monitor pricing](https://azure.microsoft.com/en-us/pricing/details/monitor/) · [Sentinel in the Defender portal](https://learn.microsoft.com/en-us/azure/sentinel/microsoft-sentinel-defender-portal)

The estimate can change if billable data sources send logs to the workspace or if extended retention, data export, the Sentinel data lake, or playbooks are enabled. Check Azure Cost Management after the lab runs to verify actual charges.

**Deployment status is pending your explicit approval.** Review the estimate, the target lab subscription, and the Terraform plan before approving any Azure changes. Approval covers the lab workspace, Sentinel onboarding, the Azure Activity connector and its policy assignment, one analytics rule, and the test events. Any addition that could increase costs requires a revised estimate and approval.

## 1. Provision the lab workspace

Use a dedicated Azure lab subscription. You need Azure CLI, Terraform, and permission to create the resource group and workspace, enable Sentinel, and configure the Azure Activity connector and its policy assignment. Check that `Microsoft.OperationalInsights` and `Microsoft.SecurityInsights` are registered in the subscription before applying.

From this project directory, sign in and select your lab subscription.

```powershell
az login
az account set --subscription '<lab-subscription-id>'
$env:TF_VAR_subscription_id = az account show --query id -o tsv
terraform init
terraform fmt -check
terraform validate
terraform plan -out=sentinel.tfplan
```

After explicit deployment approval, run `terraform apply sentinel.tfplan` and `terraform output workspace_name`. This creates `rg-p20-sentinel`, the Log Analytics workspace, and Sentinel onboarding for that workspace.

## 2. Connect Azure Activity

1. Open the **Microsoft Defender portal** and select the lab workspace. If it isn't listed, connect it using the [Defender portal onboarding guide](https://learn.microsoft.com/en-us/unified-secops/microsoft-sentinel-onboard).
2. In Sentinel **Content hub**, install the **Azure Activity** solution. In **Data connectors**, open **Azure Activity** and launch the Azure Policy assignment wizard.
3. Select the lab subscription and set the destination to the Terraform workspace. Give the assignment a recognizable name and record its scope and name for cleanup. If the wizard offers a remediation task for the existing subscription, create it and allow the assignment to finish configuring log forwarding. [Microsoft Sentinel onboarding quickstart](https://learn.microsoft.com/en-us/azure/sentinel/quickstart-onboard)
4. Generate a smoke-test event, then look for it in the lab workspace's logs. Allow time for the first records to arrive. If no events appear, check the policy remediation result and the subscription Activity Log diagnostic settings.

```powershell
az deployment group create --resource-group rg-p20-sentinel --name sentinel-lab-smoke --template-file ./test-deployment.json
```

```kusto
AzureActivity
| where ResourceGroup =~ "rg-p20-sentinel"
| where OperationNameValue =~ "Microsoft.Resources/deployments/write"
| project TimeGenerated, ActivityStatusValue, Caller, ResourceId, CorrelationId
| order by TimeGenerated desc
```

## 3. Detect and investigate a fresh event

In the Defender portal, open **Investigation & response → Detection → Analytics**. Create an enabled scheduled query rule called **Successful ARM deployment in the Sentinel lab** and paste in [azure-deployment.kql](azure-deployment.kql).

| Setting | Value |
| --- | --- |
| Severity | Low |
| Run query every | 15 minutes |
| Look up data from the last | 1 hour |
| Alert threshold | Greater than 0 |
| Incident creation | Enabled |

The one-hour lookback gives delayed events time to arrive. The query limits matches to records ingested within a single 15-minute rule interval. [Scheduled rule setup](https://learn.microsoft.com/en-us/azure/sentinel/create-analytics-rules) · [Ingestion delay guidance](https://learn.microsoft.com/en-us/azure/sentinel/ingestion-delay)

With the rule active, generate another event under a different deployment name.

```powershell
az deployment group create --resource-group rg-p20-sentinel --name sentinel-lab-detection --template-file ./test-deployment.json
```

After ingestion and the next rule run, open the incident in the Defender portal. Use the alert's events or the workspace logs to identify the caller, timestamp, deployment resource ID, and correlation ID. If the incident includes the earlier smoke test, use the deployment name in the resource ID to select the fresh event. Compare the correlation ID with the Azure Activity Log and record that the deployment was an authorized lab test before closing the incident. If an alert is missing, run the query without its `ingestion_time()` filter to check for the event, then review the scheduled rule's status and settings. [AzureActivity schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/azureactivity)

## 4. Clean up

Remove the connector's lab policy assignment and any subscription Activity Log diagnostic setting it created that targets this workspace. Removing the policy alone can leave the diagnostic setting in place. In this directory, review `terraform plan -destroy` and run `terraform destroy` when you're ready to remove the lab resource group and workspace.
