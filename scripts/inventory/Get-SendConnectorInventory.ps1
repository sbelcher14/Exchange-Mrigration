<#
.SYNOPSIS
Exports Send Connector routing, TLS, source server, and address space configuration.

.DESCRIPTION
Designed for hybrid Exchange documentation, migration planning, and change reviews before connector updates.

.EXAMPLE
.\Get-SendConnectorInventory.ps1
#>
[CmdletBinding()]
param(
    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'SendConnectorInventory' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-SendConnector') -Required | Out-Null

    $Report = Get-SendConnector -ErrorAction Stop | Sort-Object Name | ForEach-Object {
        [pscustomobject]@{
            Name                   = $_.Name
            Identity               = $_.Identity
            Enabled                = $_.Enabled
            AddressSpaces          = ($_.AddressSpaces -join '; ')
            DNSRoutingEnabled      = $_.DNSRoutingEnabled
            SmartHosts             = ($_.SmartHosts -join '; ')
            RequireTLS             = $_.RequireTLS
            TlsAuthLevel           = $_.TlsAuthLevel
            TlsDomain              = $_.TlsDomain
            SourceTransportServers = ($_.SourceTransportServers -join '; ')
            ScopedConnector        = $_.IsScopedConnector
            MaxMessageSize         = $_.MaxMessageSize
            ProtocolLoggingLevel   = $_.ProtocolLoggingLevel
            Comment                = $_.Comment
            InventoryStatus        = if ($_.Enabled -and $_.RequireTLS) { 'SecureEnabled' } elseif ($_.Enabled) { 'ReviewTLS' } else { 'Disabled' }
            CheckedAt              = Get-Date
        }
    }

    $Summary = @{
        Connectors      = @($Report).Count
        Enabled         = @($Report | Where-Object Enabled -eq $true).Count
        TlsRequired     = @($Report | Where-Object RequireTLS -eq $true).Count
        ReviewTls       = @($Report | Where-Object InventoryStatus -eq 'ReviewTLS').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'send-connector-inventory.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Send Connector Inventory' -Data $Report -Summary $Summary -FileName 'send-connector-inventory.html'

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
