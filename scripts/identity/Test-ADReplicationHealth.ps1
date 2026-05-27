<#
.SYNOPSIS
Validates Active Directory replication health for domain controllers supporting Exchange.

.DESCRIPTION
Uses Active Directory replication cmdlets to report replication failures, latency, and partner metadata.
This is useful before Exchange maintenance, hybrid changes, schema work, and migration waves.

.EXAMPLE
.\Test-ADReplicationHealth.ps1 -MaxDeltaMinutes 60
#>
[CmdletBinding()]
param(
    [string[]] $DomainController,

    [ValidateRange(5, 10080)]
    [int] $MaxDeltaMinutes = 60,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'ADReplicationHealth' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-ADDomainController', 'Get-ADReplicationPartnerMetadata') -Required | Out-Null

    $DomainControllers = if ($DomainController) {
        foreach ($Name in $DomainController) {
            Get-ADDomainController -Identity $Name -ErrorAction Stop
        }
    }
    else {
        Get-ADDomainController -Filter * -ErrorAction Stop
    }

    $Report = foreach ($Dc in $DomainControllers) {
        $Metadata = @(Get-ADReplicationPartnerMetadata -Target $Dc.HostName -Scope Server -ErrorAction Stop)
        foreach ($Partner in $Metadata) {
            $DeltaMinutes = if ($Partner.LastReplicationSuccess) {
                [math]::Round(((Get-Date) - $Partner.LastReplicationSuccess).TotalMinutes, 1)
            }
            else {
                $null
            }

            $Status = 'Healthy'
            if ($Partner.ConsecutiveReplicationFailures -gt 0) {
                $Status = 'ReplicationFailure'
            }
            elseif ($DeltaMinutes -and $DeltaMinutes -gt $MaxDeltaMinutes) {
                $Status = 'LatencyWarning'
            }

            [pscustomobject]@{
                DomainController              = $Dc.HostName
                Site                          = $Dc.Site
                Partner                       = $Partner.Partner
                Partition                     = $Partner.Partition
                LastReplicationSuccess        = $Partner.LastReplicationSuccess
                LastReplicationAttempt        = $Partner.LastReplicationAttempt
                ConsecutiveReplicationFailures = $Partner.ConsecutiveReplicationFailures
                LastReplicationResult         = $Partner.LastReplicationResult
                DeltaMinutes                  = $DeltaMinutes
                Status                        = $Status
                CheckedAt                     = Get-Date
            }
        }
    }

    $Summary = @{
        DomainControllers = @($DomainControllers).Count
        ReplicationLinks  = @($Report).Count
        Healthy           = @($Report | Where-Object Status -eq 'Healthy').Count
        LatencyWarnings   = @($Report | Where-Object Status -eq 'LatencyWarning').Count
        Failures          = @($Report | Where-Object Status -eq 'ReplicationFailure').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'ad-replication-health.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Active Directory Replication Health' -Data $Report -Summary $Summary -FileName 'ad-replication-health.html'

    [pscustomobject]@{
        RunId      = $Context.RunId
        CsvReport  = $CsvPath
        HtmlReport = $HtmlPath
        Summary    = $Summary
    }
}
catch {
    Write-ToolkitLog -Context $Context -Level ERROR -Message $_.Exception.Message
    throw
}
finally {
    if ($TranscriptStarted) {
        Stop-ToolkitTranscript -Context $Context
    }
}
