<#
.SYNOPSIS
Reports Database Availability Group copy, replay, and content index health.

.DESCRIPTION
Collects mailbox database copy status and flags copy/replay queue thresholds for Exchange DAG operations.

.EXAMPLE
.\Get-DagReplicationReport.ps1 -CopyQueueWarning 10 -ReplayQueueWarning 50
#>
[CmdletBinding()]
param(
    [string[]] $Database,

    [ValidateRange(0, 100000)]
    [int] $CopyQueueWarning = 10,

    [ValidateRange(0, 100000)]
    [int] $ReplayQueueWarning = 50,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'DagReplicationReport' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-MailboxDatabaseCopyStatus') -Required | Out-Null

    $Copies = if ($Database) {
        foreach ($Name in $Database) {
            Get-MailboxDatabaseCopyStatus -Identity $Name -ErrorAction Stop
        }
    }
    else {
        try {
            Get-MailboxDatabaseCopyStatus -Identity * -ErrorAction Stop
        }
        catch {
            Get-MailboxDatabaseCopyStatus -ErrorAction Stop
        }
    }

    $Report = foreach ($Copy in $Copies) {
        $Alert = 'Healthy'
        if ($Copy.Status -notin @('Mounted', 'Healthy')) {
            $Alert = 'CopyStatus'
        }
        elseif ($Copy.CopyQueueLength -ge $CopyQueueWarning -or $Copy.ReplayQueueLength -ge $ReplayQueueWarning) {
            $Alert = 'QueueWarning'
        }
        elseif ($Copy.ContentIndexState -notin @('Healthy', 'Disabled')) {
            $Alert = 'ContentIndex'
        }

        [pscustomobject]@{
            Name                   = $Copy.Name
            DatabaseName           = $Copy.DatabaseName
            MailboxServer          = $Copy.MailboxServer
            Status                 = $Copy.Status
            CopyQueueLength        = $Copy.CopyQueueLength
            ReplayQueueLength      = $Copy.ReplayQueueLength
            ContentIndexState      = $Copy.ContentIndexState
            ActivationPreference   = $Copy.ActivationPreference
            LatestAvailableLogTime = $Copy.LatestAvailableLogTime
            LastInspectedLogTime   = $Copy.LastInspectedLogTime
            Alert                  = $Alert
            CheckedAt              = Get-Date
        }
    }

    $Summary = @{
        CopiesChecked       = @($Report).Count
        Healthy             = @($Report | Where-Object Alert -eq 'Healthy').Count
        CopyStatusIssues    = @($Report | Where-Object Alert -eq 'CopyStatus').Count
        QueueWarnings       = @($Report | Where-Object Alert -eq 'QueueWarning').Count
        ContentIndexIssues  = @($Report | Where-Object Alert -eq 'ContentIndex').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'dag-replication-report.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'DAG Replication Report' -Data $Report -Summary $Summary -FileName 'dag-replication-report.html'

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
