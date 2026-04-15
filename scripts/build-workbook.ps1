param(
    [string]$Version,
    [string]$CommitSha,
    [string]$ReleaseTimeUtc,
    [string]$OutputPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'azuredeploy.json')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-GitValue {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,
        [Parameter(Mandatory = $true)]
        [string]$Fallback
    )

    try {
        $result = git @Arguments 2>$null
        if ($LASTEXITCODE -eq 0 -and $result) {
            return ($result | Select-Object -First 1).Trim()
        }
    }
    catch {
    }

    return $Fallback
}

if (-not $Version) {
    $commitCount = Get-GitValue -Arguments @('rev-list', '--count', 'HEAD') -Fallback '1'
    $Version = "Version $commitCount"
}

if (-not $CommitSha) {
    $CommitSha = Get-GitValue -Arguments @('rev-parse', '--short', 'HEAD') -Fallback 'manual'
}

if (-not $ReleaseTimeUtc) {
    $ReleaseTimeUtc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss UTC')
}

$workbookJson = @"
{
  "version": "Notebook/1.0",
  "items": [
    {
      "type": 1,
      "content": {
        "json": "# Defender CSPM Dashboard\n---\nThis workbook provides a comprehensive view of your Cloud Security Posture Management across Azure and AWS environments.\n\n**$Version**  \n**Commit:** $CommitSha  \n**Release Time (UTC):** $ReleaseTimeUtc  \n**Selected Time Range:** {TimeRange:label}"
      },
      "name": "header"
    },
    {
      "type": 9,
      "content": {
        "version": "KqlParameterItem/1.0",
        "parameters": [
          {
            "id": "a2947571-0c80-4c41-9e66-01onal2b000a",
            "version": "KqlParameterItem/1.0",
            "name": "TimeRange",
            "type": 4,
            "isRequired": true,
            "typeSettings": {
              "selectableValues": [
                { "durationMs": 2592000000 },
                { "durationMs": 5184000000 },
                { "durationMs": 7776000000 },
                { "durationMs": 15552000000 },
                { "durationMs": 31536000000 }
              ],
              "allowCustom": true
            },
            "value": { "durationMs": 15552000000 },
            "label": "Time Range"
          },
          {
            "id": "b3057682-1d91-5d52-af77-12pnl3c111b",
            "version": "KqlParameterItem/1.0",
            "name": "Subscription",
            "type": 6,
            "isRequired": false,
            "multiSelect": true,
            "quote": "'",
            "delimiter": ",",
            "typeSettings": {
              "additionalResourceOptions": [
                "value::all"
              ],
              "includeAll": true
            },
            "value": [
              "value::all"
            ],
            "label": "Subscription"
          },
          {
            "id": "c4168793-2ea2-6e63-b088-23qml4d222c",
            "version": "KqlParameterItem/1.0",
            "name": "Workspace",
            "type": 5,
            "isRequired": true,
            "multiSelect": true,
            "quote": "'",
            "delimiter": ",",
            "query": "where type =~ 'microsoft.operationalinsights/workspaces'",
            "crossComponentResources": [
              "{Subscription}"
            ],
            "typeSettings": {
              "additionalResourceOptions": [
                "value::all"
              ],
              "includeAll": true,
              "showDefault": false
            },
            "queryType": 1,
            "resourceType": "microsoft.resourcegraph/resources",
            "value": [
              "value::all"
            ],
            "label": "Log Analytics Workspace"
          }
        ],
        "style": "pills",
        "queryType": 0,
        "resourceType": "microsoft.operationalinsights/workspaces"
      },
      "name": "parameters"
    },
    {
      "type": 11,
      "content": {
        "version": "LinkItem/1.0",
        "style": "tabs",
        "links": [
          {
            "id": "tab-secure-score",
            "cellValue": "selectedTab",
            "linkTarget": "parameter",
            "linkLabel": "1. Secure Score",
            "subTarget": "SecureScore",
            "style": "link"
          },
          {
            "id": "tab-rec-severity",
            "cellValue": "selectedTab",
            "linkTarget": "parameter",
            "linkLabel": "2. Recommendations by Severity",
            "subTarget": "RecBySeverity",
            "style": "link"
          },
          {
            "id": "tab-alerts-severity",
            "cellValue": "selectedTab",
            "linkTarget": "parameter",
            "linkLabel": "3. Alerts by Severity",
            "subTarget": "AlertsBySeverity",
            "style": "link"
          },
          {
            "id": "tab-pending",
            "cellValue": "selectedTab",
            "linkTarget": "parameter",
            "linkLabel": "4. Pending on Teams",
            "subTarget": "PendingOnTeams",
            "style": "link"
          },
          {
            "id": "tab-fixed",
            "cellValue": "selectedTab",
            "linkTarget": "parameter",
            "linkLabel": "5. Fixed Recommendations",
            "subTarget": "FixedRecs",
            "style": "link"
          },
          {
            "id": "tab-exempted",
            "cellValue": "selectedTab",
            "linkTarget": "parameter",
            "linkLabel": "6. Exempted Recommendations",
            "subTarget": "ExemptedRecs",
            "style": "link"
          }
        ]
      },
      "name": "tabs"
    },
    {
      "type": 12,
      "content": {
        "version": "NotebookGroup/1.0",
        "groupType": "editable",
        "items": [
          {
            "type": 1,
            "content": {
              "json": "## Overall Secure Score - Monthly Trend\nMonthly history is derived from Azure Resource Graph change history when it exists. If no historical secure-score changes are present in the selected window, the current month snapshot is still shown."
            },
            "name": "score-header"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "resourcechanges\n| extend changeTime = todatetime(properties.changeAttributes.timestamp), targetResourceType = tostring(properties.targetResourceType), changes = todynamic(properties.changes)\n| where changeTime {TimeRange} and changeTime < startofmonth(now())\n| where targetResourceType =~ 'microsoft.security/securescores'\n| extend ScorePercentage = todouble(coalesce(changes['properties.score.percentage'].newValue, changes['properties.score.percentage'].previousValue))\n| extend EnvironmentRaw = tostring(coalesce(changes['properties.environment'].newValue, changes['properties.environment'].previousValue))\n| where isnotnull(ScorePercentage)\n| extend Environment = case(EnvironmentRaw contains 'AWS', 'AWS', EnvironmentRaw contains 'GCP', 'GCP', 'Azure')\n| extend Month = startofmonth(changeTime), SecureScore = round(ScorePercentage * 100, 1)\n| project Month, Environment, SecureScore\n| union (\n    SecurityResources\n    | where type == 'microsoft.security/securescores'\n    | extend SecureScore = round(todouble(properties.score.percentage) * 100, 1)\n    | extend EnvironmentRaw = tostring(properties.environment)\n    | extend Environment = case(EnvironmentRaw contains 'AWS', 'AWS', EnvironmentRaw contains 'GCP', 'GCP', 'Azure')\n    | project Month = startofmonth(now()), Environment, SecureScore\n)\n| summarize AvgScore = round(avg(SecureScore), 1) by Month, Environment\n| order by Month asc",
              "size": 0,
              "title": "Secure Score Trend by Month and Environment",
              "noDataMessage": "No secure score data was found for the selected subscriptions.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "linechart",
              "chartSettings": {
                "xAxis": "Month",
                "yAxis": [
                  "AvgScore"
                ],
                "group": "Environment",
                "ySettings": {
                  "min": 0,
                  "max": 100
                }
              }
            },
            "name": "score-trend-arg"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/securescores'\n| extend SecureScore = round(todouble(properties.score.percentage) * 100, 1)\n| extend Environment = case(\n    tostring(properties.environment) contains 'AWS', 'AWS',\n    tostring(properties.environment) contains 'GCP', 'GCP',\n    'Azure'\n)\n| project subscriptionId, DisplayName = tostring(properties.displayName), Environment, SecureScore\n| order by SecureScore asc",
              "size": 0,
              "title": "Current Secure Score by Subscription / Connector",
              "noDataMessage": "No current secure score data found.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "table"
            },
            "name": "score-current-table"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/securescores'\n| extend SecureScore = round(todouble(properties.score.percentage) * 100, 1)\n| extend Environment = case(\n    tostring(properties.environment) contains 'AWS', 'AWS',\n    tostring(properties.environment) contains 'GCP', 'GCP',\n    'Azure'\n)\n| summarize AvgScore = round(avg(SecureScore), 1) by Environment\n| order by Environment asc",
              "size": 1,
              "title": "Average Secure Score by Environment",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "tiles",
              "tileSettings": {
                "titleContent": {
                  "columnMatch": "Environment",
                  "formatter": 1
                },
                "leftContent": {
                  "columnMatch": "AvgScore",
                  "formatter": 12,
                  "numberFormat": {
                    "unit": 1,
                    "options": {
                      "style": "decimal",
                      "maximumFractionDigits": 1
                    }
                  }
                }
              }
            },
            "name": "score-tiles"
          }
        ]
      },
      "conditionalVisibility": {
        "parameterName": "selectedTab",
        "comparison": "isEqualTo",
        "value": "SecureScore"
      },
      "name": "group-secure-score"
    },
    {
      "type": 12,
      "content": {
        "version": "NotebookGroup/1.0",
        "groupType": "editable",
        "items": [
          {
            "type": 1,
            "content": {
              "json": "## Security Recommendations by Severity\nMonthly count of unhealthy recommendations grouped by severity."
            },
            "name": "rec-sev-header"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments'\n| where tostring(properties.status.code) == 'Unhealthy'\n| extend Severity = tostring(properties.metadata.severity)\n| extend AssessmentDate = todatetime(properties.status.statusChangeDate)\n| extend Month = iff(isnotempty(AssessmentDate), startofmonth(AssessmentDate), startofmonth(now()))\n| summarize RecommendationCount = count() by Month, Severity\n| order by Month asc, Severity asc",
              "size": 0,
              "title": "Recommendation Count by Severity (Monthly)",
              "noDataMessage": "No unhealthy recommendations found.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "barchart",
              "chartSettings": {
                "xAxis": "Month",
                "yAxis": [
                  "RecommendationCount"
                ],
                "group": "Severity"
              }
            },
            "name": "rec-sev-chart"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments'\n| where tostring(properties.status.code) == 'Unhealthy'\n| extend Severity = tostring(properties.metadata.severity)\n| extend RecommendationName = tostring(properties.displayName)\n| summarize ResourceCount = count() by RecommendationName, Severity\n| order by Severity asc, ResourceCount desc",
              "size": 0,
              "title": "Unhealthy Recommendations Detail",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "table"
            },
            "name": "rec-sev-table"
          }
        ]
      },
      "conditionalVisibility": {
        "parameterName": "selectedTab",
        "comparison": "isEqualTo",
        "value": "RecBySeverity"
      },
      "name": "group-rec-severity"
    },
    {
      "type": 12,
      "content": {
        "version": "NotebookGroup/1.0",
        "groupType": "editable",
        "items": [
          {
            "type": 1,
            "content": {
              "json": "## Security Alerts by Severity\nMonthly count of security alerts grouped by severity from the selected Log Analytics workspace."
            },
            "name": "alerts-header"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityAlert\n| where TimeGenerated {TimeRange}\n| extend Month = startofmonth(TimeGenerated)\n| extend Severity = AlertSeverity\n| summarize AlertCount = count() by Month, Severity\n| order by Month asc, Severity asc",
              "size": 0,
              "title": "Security Alerts by Severity (Monthly Trend)",
              "noDataMessage": "No security alerts found in the selected time range.",
              "timeContext": {
                "durationMs": 0
              },
              "timeContextFromParameter": "TimeRange",
              "queryType": 0,
              "resourceType": "microsoft.operationalinsights/workspaces",
              "crossComponentResources": [
                "{Workspace}"
              ],
              "visualization": "barchart",
              "chartSettings": {
                "xAxis": "Month",
                "yAxis": [
                  "AlertCount"
                ],
                "group": "Severity"
              }
            },
            "name": "alerts-chart"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityAlert\n| where TimeGenerated {TimeRange}\n| extend Severity = AlertSeverity\n| summarize AlertCount = count() by Severity\n| order by AlertCount desc",
              "size": 1,
              "title": "Total Alerts by Severity",
              "noDataMessage": "No alerts found.",
              "timeContext": {
                "durationMs": 0
              },
              "timeContextFromParameter": "TimeRange",
              "queryType": 0,
              "resourceType": "microsoft.operationalinsights/workspaces",
              "crossComponentResources": [
                "{Workspace}"
              ],
              "visualization": "piechart"
            },
            "name": "alerts-pie"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityAlert\n| where TimeGenerated {TimeRange}\n| extend Month = startofmonth(TimeGenerated)\n| extend Severity = AlertSeverity\n| summarize AlertCount = count() by Month, Severity, AlertName = DisplayName\n| order by Month desc, AlertCount desc",
              "size": 0,
              "title": "Alert Details (Monthly)",
              "noDataMessage": "No alerts found.",
              "timeContext": {
                "durationMs": 0
              },
              "timeContextFromParameter": "TimeRange",
              "queryType": 0,
              "resourceType": "microsoft.operationalinsights/workspaces",
              "crossComponentResources": [
                "{Workspace}"
              ],
              "visualization": "table"
            },
            "name": "alerts-table"
          }
        ]
      },
      "conditionalVisibility": {
        "parameterName": "selectedTab",
        "comparison": "isEqualTo",
        "value": "AlertsBySeverity"
      },
      "name": "group-alerts-severity"
    },
    {
      "type": 12,
      "content": {
        "version": "NotebookGroup/1.0",
        "groupType": "editable",
        "items": [
          {
            "type": 1,
            "content": {
              "json": "## Recommendations Pending on Teams / Individuals\nCount of recommendations pending on other teams or individuals based on governance assignment."
            },
            "name": "pending-header"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments/governanceassignments'\n| extend AssignedTo = tostring(properties.owner)\n| extend Status = tostring(properties.governanceStatus)\n| where Status != 'Completed'\n| summarize PendingCount = count() by AssignedTo\n| order by PendingCount desc",
              "size": 0,
              "title": "Pending Recommendations by Assigned Owner",
              "noDataMessage": "No governance assignments found. Ensure Defender CSPM governance rules are configured.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "barchart",
              "chartSettings": {
                "xAxis": "AssignedTo",
                "yAxis": [
                  "PendingCount"
                ]
              }
            },
            "name": "pending-bar"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments/governanceassignments'\n| extend AssignedTo = tostring(properties.owner)\n| extend DueDate = todatetime(properties.remediationDueDate)\n| extend Status = tostring(properties.governanceStatus)\n| extend IsOverdue = iff(DueDate < now() and Status != 'Completed', 'Overdue', 'On Track')\n| where Status != 'Completed'\n| extend RecommendationName = tostring(properties.displayName)\n| summarize PendingCount = count(), OverdueCount = countif(IsOverdue == 'Overdue') by AssignedTo\n| order by PendingCount desc",
              "size": 0,
              "title": "Pending Recommendations by Owner with Overdue Count",
              "noDataMessage": "No governance assignments found.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "table"
            },
            "name": "pending-table"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments/governanceassignments'\n| extend AssignedTo = tostring(properties.owner)\n| extend DueDate = todatetime(properties.remediationDueDate)\n| extend Status = tostring(properties.governanceStatus)\n| where Status != 'Completed'\n| extend RecommendationName = tostring(properties.displayName)\n| project AssignedTo, RecommendationName, Status, DueDate\n| order by AssignedTo asc, DueDate asc",
              "size": 0,
              "title": "Detailed Pending Assignments",
              "noDataMessage": "No pending governance assignments found.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "table"
            },
            "name": "pending-detail"
          }
        ]
      },
      "conditionalVisibility": {
        "parameterName": "selectedTab",
        "comparison": "isEqualTo",
        "value": "PendingOnTeams"
      },
      "name": "group-pending"
    },
    {
      "type": 12,
      "content": {
        "version": "NotebookGroup/1.0",
        "groupType": "editable",
        "items": [
          {
            "type": 1,
            "content": {
              "json": "## Fixed Recommendations (Last Month)\nRecommendations resolved in the previous calendar month, including counts by type and severity."
            },
            "name": "fixed-header"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments'\n| where tostring(properties.status.code) == 'Healthy'\n| extend StatusChangeDate = todatetime(properties.status.statusChangeDate)\n| where StatusChangeDate >= startofmonth(ago(30d)) and StatusChangeDate < startofmonth(now())\n| extend RecommendationName = tostring(properties.displayName)\n| extend Severity = tostring(properties.metadata.severity)\n| summarize FixedCount = count() by RecommendationName, Severity\n| order by FixedCount desc",
              "size": 0,
              "title": "Fixed Recommendations Last Month (by Type)",
              "noDataMessage": "No fixed recommendations found for last month.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "table"
            },
            "name": "fixed-table"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments'\n| where tostring(properties.status.code) == 'Healthy'\n| extend StatusChangeDate = todatetime(properties.status.statusChangeDate)\n| where StatusChangeDate >= startofmonth(ago(30d)) and StatusChangeDate < startofmonth(now())\n| extend Severity = tostring(properties.metadata.severity)\n| summarize FixedCount = count() by Severity\n| order by FixedCount desc",
              "size": 1,
              "title": "Fixed Recommendations Summary by Severity",
              "noDataMessage": "No fixed recommendations found.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "piechart"
            },
            "name": "fixed-pie"
          }
        ]
      },
      "conditionalVisibility": {
        "parameterName": "selectedTab",
        "comparison": "isEqualTo",
        "value": "FixedRecs"
      },
      "name": "group-fixed"
    },
    {
      "type": 12,
      "content": {
        "version": "NotebookGroup/1.0",
        "groupType": "editable",
        "items": [
          {
            "type": 1,
            "content": {
              "json": "## Exempted Recommendations\nRecommendations that have been exempted, grouped by title and the count of affected resources."
            },
            "name": "exempted-header"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments'\n| where tostring(properties.status.code) == 'NotApplicable' and tostring(properties.status.cause) == 'Exempt'\n| extend RecommendationTitle = tostring(properties.displayName)\n| extend ResourceId = tolower(tostring(properties.resourceDetails.Id))\n| summarize ExemptedResourceCount = dcount(ResourceId) by RecommendationTitle\n| order by ExemptedResourceCount desc",
              "size": 0,
              "title": "Exempted Recommendations by Title with Resource Count",
              "noDataMessage": "No exempted recommendations found.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "table"
            },
            "name": "exempted-table"
          },
          {
            "type": 3,
            "content": {
              "version": "KqlItem/1.0",
              "query": "SecurityResources\n| where type == 'microsoft.security/assessments'\n| where tostring(properties.status.code) == 'NotApplicable' and tostring(properties.status.cause) == 'Exempt'\n| extend RecommendationTitle = tostring(properties.displayName)\n| summarize ExemptedCount = count() by RecommendationTitle\n| order by ExemptedCount desc\n| take 15",
              "size": 0,
              "title": "Top 15 Exempted Recommendations",
              "noDataMessage": "No exempted recommendations found.",
              "queryType": 1,
              "resourceType": "microsoft.resourcegraph/resources",
              "crossComponentResources": [
                "{Subscription}"
              ],
              "visualization": "barchart",
              "chartSettings": {
                "xAxis": "RecommendationTitle",
                "yAxis": [
                  "ExemptedCount"
                ]
              }
            },
            "name": "exempted-chart"
          }
        ]
      },
      "conditionalVisibility": {
        "parameterName": "selectedTab",
        "comparison": "isEqualTo",
        "value": "ExemptedRecs"
      },
      "name": "group-exempted"
    }
  ],
  "isLocked": false,
  "fallbackResourceIds": [
    "Azure Security Center"
  ]
}
"@

$workbook = $workbookJson | ConvertFrom-Json
$serializedData = $workbook | ConvertTo-Json -Depth 100 -Compress
$serializedData = $serializedData -replace "\\'", "'"

$template = [ordered]@{
    '$schema' = 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
    contentVersion = '1.0.0.0'
    parameters = [ordered]@{
        workbookDisplayName = [ordered]@{
            type = 'string'
            defaultValue = 'Defender CSPM Dashboard'
            metadata = [ordered]@{
                description = 'Display name for the Azure Workbook'
            }
        }
        workbookType = [ordered]@{
            type = 'string'
            defaultValue = 'workbook'
            allowedValues = @('workbook')
            metadata = [ordered]@{
                description = 'The gallery type of the workbook'
            }
        }
        workbookSourceId = [ordered]@{
            type = 'string'
            defaultValue = 'Azure Security Center'
            metadata = [ordered]@{
                description = 'The source of the workbook'
            }
        }
        workbookId = [ordered]@{
            type = 'string'
            defaultValue = '973356b6-44e4-4393-ab12-ebde5f0c4247'
            metadata = [ordered]@{
                description = 'Stable workbook resource ID. Keep this value to update the same workbook on redeploy.'
            }
        }
    }
    resources = @(
        [ordered]@{
            type = 'Microsoft.Insights/workbooks'
            apiVersion = '2023-06-01'
            name = "[parameters('workbookId')]"
            location = "[resourceGroup().location]"
            kind = 'shared'
            properties = [ordered]@{
                displayName = "[parameters('workbookDisplayName')]"
                serializedData = $serializedData
                version = 'Notebook/1.0'
                sourceId = "[parameters('workbookSourceId')]"
                category = "[parameters('workbookType')]"
            }
        }
    )
    outputs = [ordered]@{
        workbookId = [ordered]@{
            type = 'string'
            value = "[resourceId('Microsoft.Insights/workbooks', parameters('workbookId'))]"
        }
    }
}

$outputDirectory = Split-Path -Parent $OutputPath
if ($outputDirectory -and -not (Test-Path $outputDirectory)) {
    New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
}

$templateJson = $template | ConvertTo-Json -Depth 100
$templateJson = $templateJson -replace "\\'", "'"
$templateJson = $templateJson.Replace("[parameters(\u0027workbookId\u0027)]", "[parameters('workbookId')]")
$templateJson = $templateJson.Replace("[parameters(\u0027workbookDisplayName\u0027)]", "[parameters('workbookDisplayName')]")
$templateJson = $templateJson.Replace("[parameters(\u0027workbookSourceId\u0027)]", "[parameters('workbookSourceId')]")
$templateJson = $templateJson.Replace("[parameters(\u0027workbookType\u0027)]", "[parameters('workbookType')]")
$templateJson = $templateJson.Replace("[resourceId(\u0027Microsoft.Insights/workbooks\u0027, parameters(\u0027workbookId\u0027))]", "[resourceId('Microsoft.Insights/workbooks', parameters('workbookId'))]")
[System.IO.File]::WriteAllText($OutputPath, $templateJson, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Workbook template written to $OutputPath"
