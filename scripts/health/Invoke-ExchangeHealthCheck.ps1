<#
.SYNOPSIS
Runs an Exchange server health summary across services, components, database copies, and optional queues.

.DESCRIPTION
This script is intended for Exchange 2016/2019 hybrid environments. It collects operational health signals
from Exchange Management Shell cmdlets and exports structured JSONL logs, CSV output, and an HTML summary.

.PARAMETER Server
Optional Exchange server names. When omitted, all Mailbox role servers are discovered with Get-ExchangeServer.

.PARAMETER IncludeQueues
Includes transport queue depth in the health score. Requires the Exchange Transport tools on the current session.

.PARAMETER EnableTranscript
Starts a PowerShell transcript for the run.

.EXAMPLE
.\Invoke-ExchangeHealthCheck.ps1 -IncludeQueues -EnableTranscript
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string[]] $Server,

    [switch] $IncludeQueues,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output'),

    [ValidateScript({ Test-Path $_ })]
    [string] $SettingsPath = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'config/toolkit.settings.psd1')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Settings = Import-PowerShellDataFile -Path $SettingsPath
$Context = New-ToolkitRunContext -OperationName 'ExchangeHealthCheck' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    $RequiredCommands = @('Get-ExchangeServer', 'Test-ServiceHealth', 'Get-ServerComponentState', 'Get-MailboxDatabaseCopyStatus')
    if ($IncludeQueues) {
        $RequiredCommands += 'Get-Queue'
    }
    Test-ToolkitCommand -Name $RequiredCommands -Required | Out-Null

    $ExchangeServers = @(Get-ToolkitExchangeServer -Server $Server -Role Mailbox)
    Write-ToolkitLog -Context $Context -Level INFO -Message 'Collected Exchange server inventory.' -Data @{ count = $ExchangeServers.Count }

    $Report = foreach ($ExchangeServer in $ExchangeServers) {
        $ServerName = $ExchangeServer.Name
        $ServiceResult = Test-ServiceHealth -Server $ServerName -ErrorAction Stop
        $Components = @(Get-ServerComponentState -Identity $ServerName -ErrorAction Stop)
        $DatabaseCopies = @(Get-MailboxDatabaseCopyStatus -Server $ServerName -ErrorAction SilentlyContinue)
        $Queues = @()

        if ($IncludeQueues) {
            $Queues = @(Get-Queue -Server $ServerName -ErrorAction SilentlyContinue)
        }

        $ServicesNotRunning = @($ServiceResult.ServicesNotRunning)
        $InactiveComponents = @($Components | Where-Object { $_.State -ne 'Active' })
        $UnhealthyCopies = @($DatabaseCopies | Where-Object { $_.Status -notin @('Mounted', 'Healthy') })
        $TotalQueueMessages = ($Queues | Measure-Object -Property MessageCount -Sum).Sum
        if ($null -eq $TotalQueueMessages) {
            $TotalQueueMessages = 0
        }

        $OverallStatus = 'Healthy'
        if ($ServicesNotRunning.Count -gt 0 -or $UnhealthyCopies.Count -gt 0) {
            $OverallStatus = 'Unhealthy'
        }
        elseif ($InactiveComponents.Count -gt 0 -or $TotalQueueMessages -ge $Settings.Thresholds.QueueMessageCountWarning) {
            $OverallStatus = 'Warning'
        }

        [pscustomobject]@{
            ServerName             = $ServerName
            Site                   = $ExchangeServer.Site
            Edition                = $ExchangeServer.Edition
            AdminDisplayVersion    = $ExchangeServer.AdminDisplayVersion
            RequiredServicesStatus = if ($ServicesNotRunning.Count -eq 0) { 'AllRunning' } else { 'ServiceFailures' }
            ServicesNotRunning     = $ServicesNotRunning -join '; '
            InactiveComponents     = ($InactiveComponents | ForEach-Object { "$($_.Component):$($_.State)" }) -join '; '
            DatabaseCopyIssues     = ($UnhealthyCopies | ForEach-Object { "$($_.Name):$($_.Status)" }) -join '; '
            TotalQueueMessages     = $TotalQueueMessages
            OverallStatus          = $OverallStatus
            CheckedAt              = Get-Date
        }
    }

    $Summary = @{
        ServersChecked = $Report.Count
        Healthy        = @($Report | Where-Object OverallStatus -eq 'Healthy').Count
        Warning        = @($Report | Where-Object OverallStatus -eq 'Warning').Count
        Unhealthy      = @($Report | Where-Object OverallStatus -eq 'Unhealthy').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'exchange-health-check.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Exchange Health Check' -Data $Report -Summary $Summary -FileName 'exchange-health-check.html'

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
