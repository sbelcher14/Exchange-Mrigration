<#
.SYNOPSIS
Exports mailbox size, item count, deleted item size, and last logon data.

.DESCRIPTION
Supports mailbox growth analysis, migration wave sizing, storage planning, and executive-ready reporting.
The script uses existing Exchange RBAC permissions and does not store credentials.

.EXAMPLE
.\Get-MailboxSizeReport.ps1 -ResultSize Unlimited -LargeMailboxThresholdGB 75
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string] $OrganizationalUnit,

    [ValidateNotNullOrEmpty()]
    [string] $Database,

    [ValidatePattern('^(\d+|Unlimited)$')]
    [string] $ResultSize = 'Unlimited',

    [ValidateRange(1, 500)]
    [int] $LargeMailboxThresholdGB = 75,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

function ConvertTo-ToolkitGigabyte {
    param([object] $Value)

    if ($null -eq $Value) {
        return $null
    }

    try {
        return [math]::Round($Value.ToGB(), 2)
    }
    catch {
        if ($Value.ToString() -match '\((?<Bytes>[0-9,]+) bytes\)') {
            return [math]::Round(([double]($Matches.Bytes -replace ',', '') / 1GB), 2)
        }
        return $null
    }
}

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'MailboxSizeReport' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-Mailbox', 'Get-MailboxStatistics') -Required | Out-Null

    if ($Database) {
        $Mailboxes = @(Get-Mailbox -Database $Database -ResultSize $ResultSize -ErrorAction Stop)
    }
    elseif ($OrganizationalUnit) {
        $Mailboxes = @(Get-Mailbox -OrganizationalUnit $OrganizationalUnit -RecipientTypeDetails UserMailbox -ResultSize $ResultSize -ErrorAction Stop)
    }
    else {
        $Mailboxes = @(Get-Mailbox -RecipientTypeDetails UserMailbox -ResultSize $ResultSize -ErrorAction Stop)
    }

    $Report = foreach ($Mailbox in $Mailboxes) {
        $Stats = Get-MailboxStatistics -Identity $Mailbox.Identity -ErrorAction SilentlyContinue
        $TotalSizeGB = ConvertTo-ToolkitGigabyte $Stats.TotalItemSize
        $DeletedSizeGB = ConvertTo-ToolkitGigabyte $Stats.TotalDeletedItemSize

        $Risk = 'Normal'
        if ($TotalSizeGB -ge $LargeMailboxThresholdGB) {
            $Risk = 'LargeMailbox'
        }
        elseif ($Stats.LastLogonTime -and ((Get-Date) - $Stats.LastLogonTime).TotalDays -gt 90) {
            $Risk = 'InactiveReview'
        }

        [pscustomobject]@{
            DisplayName            = $Mailbox.DisplayName
            Alias                  = $Mailbox.Alias
            PrimarySmtpAddress     = $Mailbox.PrimarySmtpAddress
            UserPrincipalName      = $Mailbox.UserPrincipalName
            Database               = $Mailbox.Database
            TotalItemSizeGB        = $TotalSizeGB
            TotalDeletedItemSizeGB = $DeletedSizeGB
            ItemCount              = $Stats.ItemCount
            DeletedItemCount       = $Stats.DeletedItemCount
            LastLogonTime          = $Stats.LastLogonTime
            LitigationHoldEnabled  = $Mailbox.LitigationHoldEnabled
            ArchiveStatus          = $Mailbox.ArchiveStatus
            RecipientTypeDetails   = $Mailbox.RecipientTypeDetails
            Risk                   = $Risk
            CheckedAt              = Get-Date
        }
    }

    $Summary = @{
        Mailboxes          = @($Report).Count
        LargeMailboxes     = @($Report | Where-Object Risk -eq 'LargeMailbox').Count
        InactiveReview     = @($Report | Where-Object Risk -eq 'InactiveReview').Count
        TotalMailboxSizeGB = [math]::Round((($Report | Measure-Object -Property TotalItemSizeGB -Sum).Sum), 2)
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'mailbox-size-report.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Mailbox Size Report' -Data $Report -Summary $Summary -FileName 'mailbox-size-report.html'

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
