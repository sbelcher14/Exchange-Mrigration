<#
.SYNOPSIS
Reports Windows service status for Exchange servers.

.DESCRIPTION
Collects required Exchange service state from target servers using PowerShell remoting fallback when needed.
Use for daily operations, monitoring integration, and maintenance window validation.

.EXAMPLE
.\Get-ExchangeServiceHealth.ps1 -Server EXCH01,EXCH02
#>
[CmdletBinding()]
param(
    [string[]] $Server,

    [string[]] $ServiceName,

    [switch] $EnableTranscript,

    [ValidateScript({ Test-Path $_ })]
    [string] $SettingsPath = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'config/toolkit.settings.psd1'),

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Settings = Import-PowerShellDataFile -Path $SettingsPath
$Context = New-ToolkitRunContext -OperationName 'ExchangeServiceHealth' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-ExchangeServer', 'Get-Service') -Required | Out-Null

    $ExchangeServers = @(Get-ToolkitExchangeServer -Server $Server -Role Mailbox)
    $ServicesToCheck = if ($ServiceName) { $ServiceName } else { $Settings.RequiredExchangeServices }

    $Report = foreach ($ExchangeServer in $ExchangeServers) {
        try {
            $Services = @(Get-Service -ComputerName $ExchangeServer.Name -Name $ServicesToCheck -ErrorAction Stop)
        }
        catch {
            Write-ToolkitLog -Context $Context -Level WARN -Message "Get-Service remote query failed for $($ExchangeServer.Name). Trying PowerShell remoting." -Data @{ error = $_.Exception.Message }
            $Services = @(Invoke-Command -ComputerName $ExchangeServer.Name -ScriptBlock {
                param([string[]] $Names)
                Get-Service -Name $Names
            } -ArgumentList (, $ServicesToCheck) -ErrorAction Stop)
        }

        foreach ($Service in $Services) {
            $StartType = if ($Service.PSObject.Properties.Name -contains 'StartType') { $Service.StartType } else { $null }
            $Health = if ($Service.Status -eq 'Running') { 'Healthy' } else { 'Stopped' }

            [pscustomobject]@{
                ServerName  = $ExchangeServer.Name
                ServiceName = $Service.Name
                DisplayName = $Service.DisplayName
                Status      = $Service.Status
                StartType   = $StartType
                Health      = $Health
                CheckedAt   = Get-Date
            }
        }
    }

    $Summary = @{
        ServersChecked = @($ExchangeServers).Count
        ServicesChecked = @($Report).Count
        Healthy         = @($Report | Where-Object Health -eq 'Healthy').Count
        Stopped         = @($Report | Where-Object Health -eq 'Stopped').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'exchange-service-health.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Exchange Service Health' -Data $Report -Summary $Summary -FileName 'exchange-service-health.html'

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
