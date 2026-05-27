<#
.SYNOPSIS
Runs the core daily Exchange operations checks from one command.

.DESCRIPTION
This is the script I would schedule first in a lab or small enterprise environment. It wraps the lower-level
toolkit scripts and creates a simple manifest showing which checks passed, warned, or failed.

It does not replace monitoring. The intent is to give an Exchange admin a clean morning snapshot or a quick
pre-change view before a maintenance window.

.PARAMETER ExchangeServer
Optional Exchange servers to pass into server-scoped checks.

.PARAMETER IncludeADReplication
Runs the AD replication health check. This requires the Active Directory PowerShell module.

.PARAMETER MigrationBatchName
Optional mailbox migration batch to include in the snapshot.

.PARAMETER ContinueOnError
Continues with the remaining checks if one check fails.

.EXAMPLE
.\Invoke-DailyOpsSnapshot.ps1 -IncludeADReplication

.EXAMPLE
.\Invoke-DailyOpsSnapshot.ps1 -ExchangeServer EXCH01,EXCH02 -MigrationBatchName Wave-03 -ContinueOnError
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string[]] $ExchangeServer,

    [switch] $IncludeADReplication,

    [ValidateNotNullOrEmpty()]
    [string] $MigrationBatchName,

    [switch] $ContinueOnError,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path $PSScriptRoot '..\output')
)

$RepositoryRoot = Split-Path -Parent $PSScriptRoot
$ModulePath = Join-Path $RepositoryRoot 'src\ExchangeToolkit\ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop

$Context = New-ToolkitRunContext -OperationName 'DailyOpsSnapshot' -OutputRoot $OutputRoot
$TranscriptStarted = $false
$Results = New-Object System.Collections.Generic.List[object]

function Invoke-SnapshotStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [string] $ScriptPath,

        [hashtable] $Parameters = @{}
    )

    $StartedAt = Get-Date
    Write-ToolkitLog -Context $Context -Level INFO -Message "Starting snapshot step [$Name]."

    try {
        $Result = & $ScriptPath @Parameters
        $FinishedAt = Get-Date

        $Results.Add([pscustomobject]@{
            StepName        = $Name
            Status          = 'Completed'
            StartedAt       = $StartedAt
            FinishedAt      = $FinishedAt
            DurationSeconds = [math]::Round(($FinishedAt - $StartedAt).TotalSeconds, 1)
            RunId           = $Result.RunId
            CsvReport       = $Result.CsvReport
            HtmlReport      = $Result.HtmlReport
            Notes           = ''
        })
    }
    catch {
        $FinishedAt = Get-Date
        $Results.Add([pscustomobject]@{
            StepName        = $Name
            Status          = 'Failed'
            StartedAt       = $StartedAt
            FinishedAt      = $FinishedAt
            DurationSeconds = [math]::Round(($FinishedAt - $StartedAt).TotalSeconds, 1)
            RunId           = ''
            CsvReport       = ''
            HtmlReport      = ''
            Notes           = $_.Exception.Message
        })

        Write-ToolkitLog -Context $Context -Level ERROR -Message "Snapshot step [$Name] failed: $($_.Exception.Message)"

        if (-not $ContinueOnError) {
            throw
        }
    }
}

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    $CommonServerParams = @{}
    if ($ExchangeServer) {
        $CommonServerParams.Server = $ExchangeServer
    }

    Invoke-SnapshotStep -Name 'Exchange Health' -ScriptPath (Join-Path $RepositoryRoot 'scripts\health\Invoke-ExchangeHealthCheck.ps1') -Parameters ($CommonServerParams + @{
        IncludeQueues = $true
        OutputRoot    = $OutputRoot
    })

    Invoke-SnapshotStep -Name 'DAG Replication' -ScriptPath (Join-Path $RepositoryRoot 'scripts\health\Get-DagReplicationReport.ps1') -Parameters @{
        OutputRoot = $OutputRoot
    }

    Invoke-SnapshotStep -Name 'Certificate Inventory' -ScriptPath (Join-Path $RepositoryRoot 'scripts\inventory\Get-ExchangeCertificateInventory.ps1') -Parameters ($CommonServerParams + @{
        OutputRoot = $OutputRoot
    })

    Invoke-SnapshotStep -Name 'Queue Health' -ScriptPath (Join-Path $RepositoryRoot 'scripts\monitoring\Get-ExchangeQueueHealth.ps1') -Parameters ($CommonServerParams + @{
        OutputRoot = $OutputRoot
    })

    if ($IncludeADReplication) {
        Invoke-SnapshotStep -Name 'AD Replication' -ScriptPath (Join-Path $RepositoryRoot 'scripts\identity\Test-ADReplicationHealth.ps1') -Parameters @{
            OutputRoot = $OutputRoot
        }
    }

    if ($MigrationBatchName) {
        Invoke-SnapshotStep -Name 'Mailbox Migration Batch' -ScriptPath (Join-Path $RepositoryRoot 'scripts\migration\Get-MailboxMigrationReport.ps1') -Parameters @{
            BatchName  = $MigrationBatchName
            OutputRoot = $OutputRoot
        }
    }

    $Summary = @{
        Steps     = $Results.Count
        Completed = @($Results | Where-Object Status -eq 'Completed').Count
        Failed    = @($Results | Where-Object Status -eq 'Failed').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Results.ToArray() -FileName 'daily-ops-snapshot-manifest.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Daily Exchange Operations Snapshot' -Data $Results.ToArray() -Summary $Summary -FileName 'daily-ops-snapshot-manifest.html'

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
