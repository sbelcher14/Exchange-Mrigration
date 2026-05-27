<#
.SYNOPSIS
Reports Exchange transport queue health and message count thresholds.

.DESCRIPTION
Collects queue status from Exchange transport servers and classifies queue risk by configurable warning and
critical message count thresholds.

.EXAMPLE
.\Get-ExchangeQueueHealth.ps1 -WarningThreshold 100 -CriticalThreshold 500
#>
[CmdletBinding()]
param(
    [string[]] $Server,

    [ValidateRange(0, 1000000)]
    [int] $WarningThreshold = 100,

    [ValidateRange(1, 1000000)]
    [int] $CriticalThreshold = 500,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'ExchangeQueueHealth' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-Queue', 'Get-ExchangeServer') -Required | Out-Null

    $ExchangeServers = @(Get-ToolkitExchangeServer -Server $Server -Role Mailbox)
    $Report = foreach ($ExchangeServer in $ExchangeServers) {
        Get-Queue -Server $ExchangeServer.Name -ErrorAction Stop | ForEach-Object {
            $Risk = 'Normal'
            if ($_.MessageCount -ge $CriticalThreshold) {
                $Risk = 'Critical'
            }
            elseif ($_.MessageCount -ge $WarningThreshold -or $_.Status -notin @('Ready', 'Active')) {
                $Risk = 'Warning'
            }

            [pscustomobject]@{
                ServerName    = $ExchangeServer.Name
                Identity      = $_.Identity
                DeliveryType  = $_.DeliveryType
                NextHopDomain = $_.NextHopDomain
                Status        = $_.Status
                MessageCount  = $_.MessageCount
                Velocity      = $_.Velocity
                Risk          = $Risk
                LastError     = $_.LastError
                CheckedAt     = Get-Date
            }
        }
    }

    $Summary = @{
        ServersChecked = $ExchangeServers.Count
        Queues         = @($Report).Count
        Normal         = @($Report | Where-Object Risk -eq 'Normal').Count
        Warning        = @($Report | Where-Object Risk -eq 'Warning').Count
        Critical       = @($Report | Where-Object Risk -eq 'Critical').Count
        TotalMessages  = ($Report | Measure-Object -Property MessageCount -Sum).Sum
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'exchange-queue-health.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Exchange Queue Health' -Data $Report -Summary $Summary -FileName 'exchange-queue-health.html'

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
