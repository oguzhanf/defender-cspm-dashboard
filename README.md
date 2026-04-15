# Defender CSPM Dashboard - Azure Workbook

An Azure Monitor Workbook for Microsoft Defender for Cloud (CSPM) that provides comprehensive security posture visibility across Azure and AWS environments.

## Dashboard Tabs

| # | Tab | Description |
|---|-----|-------------|
| 1 | **Secure Score** | Monthly secure score trend across all Azure subscriptions and AWS connectors |
| 2 | **Recommendations by Severity** | Monthly count of security recommendations by severity (High/Medium/Low) |
| 3 | **Alerts by Severity** | Monthly security alerts grouped by severity |
| 4 | **Pending on Teams** | Recommendations pending on teams/individuals based on governance assignments |
| 5 | **Fixed Recommendations** | Recommendations resolved last month with count by type |
| 6 | **Exempted Recommendations** | Exempted recommendations by title and affected resource count |

## Prerequisites

- **Microsoft Defender for Cloud** with **Defender CSPM** plan enabled
- Azure subscriptions and/or AWS connectors onboarded to Defender for Cloud
- **Governance rules** configured (for Tab 4 - Pending on Teams)
- A **Log Analytics workspace** connected to Defender for Cloud (for Tabs 1 & 3 - secure score trends and alerts)
- Reader access on the subscriptions you want to monitor

## Deployment

### Option 1: Deploy via Azure Portal

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Foguzhanf%2Fdefender-cspm-dashboard%2Fmain%2Fazuredeploy.json)

### Option 2: Deploy via Azure CLI

```bash
az deployment group create \
  --resource-group <your-resource-group> \
  --template-file azuredeploy.json \
  --parameters workbookDisplayName="Defender CSPM Dashboard"
```

### Option 3: Deploy via Azure PowerShell

```powershell
New-AzResourceGroupDeployment `
  -ResourceGroupName "<your-resource-group>" `
  -TemplateFile "azuredeploy.json" `
  -workbookDisplayName "Defender CSPM Dashboard"
```

## Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| `workbookDisplayName` | Defender CSPM Dashboard | Display name of the workbook |
| `workbookType` | workbook | Gallery type |
| `workbookSourceId` | Azure Security Center | Source for the workbook |
| `workbookId` | (auto-generated GUID) | Unique workbook instance ID |

## Data Sources

- **Azure Resource Graph (ARG)** — Used for current secure scores, recommendations, governance assignments, fixed/exempted recommendations
- **Log Analytics** — Used for historical secure score trends and security alert data (requires SecurityAlert and securescore_CL tables)

## Notes

- **Tab 1 (Secure Score)**: The line chart requires `securescore_CL` data in Log Analytics via continuous export. The tile and table views use ARG for the current snapshot.
- **Tab 3 (Alerts)**: Requires the `SecurityAlert` table in Log Analytics.
- **Tab 4 (Pending on Teams)**: Requires Defender for Cloud governance rules to be configured with owner assignments.
- **Tab 5 (Fixed Recommendations)**: Uses `statusChangeDate` from assessments to identify fixes in the previous calendar month.
- **Tab 6 (Exempted Recommendations)**: Identifies assessments with status `NotApplicable` and cause `Exempt`.

## License

MIT
