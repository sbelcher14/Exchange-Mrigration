<#
.SYNOPSIS
Finds stale user and optional shared mailboxes based on last logon age.

.DESCRIPTION
Supports license optimization, migration cleanup, and identity lifecycle reviews. Results should be reviewed with
HR, legal, records retention, and application owners before any mailbox action is taken.

.EXAMPLE
.\Find-StaleMailboxes.ps1 -InactiveDays 120 -IncludeSharedMailboxes
#>
[CmdletBinding()]
param(
    [ValidateRange(30, 3650)]
    [int] $InactiveDays = 90,

    [switch] $IncludeSharedMailboxes,

    [ValidateNotNullOrEmpty()]
    [string] $OrganizationalUnit,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'StaleMailboxDiscovery' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-Mailbox', 'Get-MailboxStatistics') -Required | Out-Null

    $RecipientTypes = if ($IncludeSharedMailboxes) {
        @('UserMailbox', 'SharedMailbox')
    }
    else {
        @('UserMailbox')
    }

    $MailboxParams = @{
        RecipientTypeDetails = $RecipientTypes
        ResultSize           = 'Unlimited'
        ErrorAction          = 'Stop'
    }
    if ($OrganizationalUnit) {
        $MailboxParams.OrganizationalUnit = $OrganizationalUnit
    }

    $CutoffDate = (Get-Date).AddDays(-1 * $InactiveDays)
    $Mailboxes = @(Get-Mailbox @MailboxParams)

    $Report = foreach ($Mailbox in $Mailboxes) {
        $Stats = Get-MailboxStatistics -Identity $Mailbox.Identity -ErrorAction SilentlyContinue
        $LastLogon = $Stats.LastLogonTime
        $IsStale = $false
        if ($null -eq $LastLogon -or $LastLogon -lt $CutoffDate) {
            $IsStale = $true
        }

        if ($IsStale) {
            $InactiveForDays = if ($LastLogon) {
                [math]::Round(((Get-Date) - $LastLogon).TotalDays, 0)
            }
            else {
                $null
            }

            [pscustomobject]@{
                DisplayName           = $Mailbox.DisplayName
                Alias                 = $Mailbox.Alias
                PrimarySmtpAddress    = $Mailbox.PrimarySmtpAddress
                UserPrincipalName     = $Mailbox.UserPrincipalName
                RecipientTypeDetails  = $Mailbox.RecipientTypeDetails
                Database              = $Mailbox.Database
                LastLogonTime         = $LastLogon
                InactiveForDays       = $InactiveForDays
                LitigationHoldEnabled = $Mailbox.LitigationHoldEnabled
                RetentionPolicy       = $Mailbox.RetentionPolicy
                HiddenFromAddressListsEnabled = $Mailbox.HiddenFromAddressListsEnabled
                RecommendedAction     = if ($Mailbox.LitigationHoldEnabled) { 'ReviewLegalHold' } else { 'ValidateOwnerAndLifecycle' }
                CheckedAt             = Get-Date
            }
        }
    }

    $Summary = @{
        MailboxesScanned = @($Mailboxes).Count
        StaleMailboxes   = @($Report).Count
        InactiveDays     = $InactiveDays
        LegalHoldReview  = @($Report | Where-Object RecommendedAction -eq 'ReviewLegalHold').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'stale-mailbox-discovery.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Stale Mailbox Discovery' -Data $Report -Summary $Summary -FileName 'stale-mailbox-discovery.html'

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
