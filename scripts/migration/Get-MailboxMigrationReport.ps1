<#
.SYNOPSIS
Reports mailbox move request status for migration waves.

.DESCRIPTION
Collects move request and move statistics data for Exchange mailbox migrations. Use this during coexistence
projects, batch migrations, and post-wave validation.

.PARAMETER BatchName
Optional migration batch name filter.

.EXAMPLE
.\Get-MailboxMigrationReport.ps1 -BatchName Wave-03
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string] $BatchName,

    [ValidateRange(1, 168)]
    [int] $StalledWarningHours = 12,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'MailboxMigrationReport' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-MoveRequest', 'Get-MoveRequestStatistics') -Required | Out-Null

    $MoveRequests = @(Get-MoveRequest -ResultSize Unlimited -ErrorAction Stop)
    if ($BatchName) {
        $MoveRequests = @($MoveRequests | Where-Object BatchName -eq $BatchName)
    }

    $Report = foreach ($Move in $MoveRequests) {
        $Stats = Get-MoveRequestStatistics -Identity $Move.Identity -ErrorAction SilentlyContinue
        $QueuedHours = if ($Stats.QueuedTimestamp) {
            [math]::Round(((Get-Date) - $Stats.QueuedTimestamp).TotalHours, 1)
        }
        else {
            $null
        }

        $MigrationRisk = 'Normal'
        if ($Move.Status -in @('Failed', 'Suspended')) {
            $MigrationRisk = 'ActionRequired'
        }
        elseif ($QueuedHours -and $QueuedHours -ge $StalledWarningHours -and $Move.Status -notin @('Completed', 'CompletedWithWarning')) {
            $MigrationRisk = 'StalledReview'
        }

        [pscustomobject]@{
            DisplayName           = $Move.DisplayName
            Alias                 = $Move.Alias
            UserPrincipalName     = $Move.UserPrincipalName
            BatchName             = $Move.BatchName
            Status                = $Move.Status
            StatusDetail          = $Stats.StatusDetail
            PercentComplete       = $Stats.PercentComplete
            SourceDatabase        = $Move.SourceDatabase
            TargetDatabase        = $Move.TargetDatabase
            TotalMailboxSize      = $Stats.TotalMailboxSize
            TotalArchiveSize      = $Stats.TotalArchiveSize
            BytesTransferred      = $Stats.BytesTransferred
            BadItemsEncountered   = $Stats.BadItemsEncountered
            LargeItemsEncountered = $Stats.LargeItemsEncountered
            QueuedHours           = $QueuedHours
            StartTimestamp        = $Stats.StartTimestamp
            CompletionTimestamp   = $Stats.CompletionTimestamp
            FailureType           = $Stats.FailureType
            FailureSide           = $Stats.FailureSide
            Message               = $Stats.Message
            MigrationRisk         = $MigrationRisk
            CheckedAt             = Get-Date
        }
    }

    $Summary = @{
        MoveRequests        = @($Report).Count
        Completed           = @($Report | Where-Object Status -eq 'Completed').Count
        InProgress          = @($Report | Where-Object Status -eq 'InProgress').Count
        Failed              = @($Report | Where-Object Status -eq 'Failed').Count
        ActionRequired      = @($Report | Where-Object MigrationRisk -eq 'ActionRequired').Count
        StalledReview       = @($Report | Where-Object MigrationRisk -eq 'StalledReview').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'mailbox-migration-report.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Mailbox Migration Report' -Data $Report -Summary $Summary -FileName 'mailbox-migration-report.html'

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
