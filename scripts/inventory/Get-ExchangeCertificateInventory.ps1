<#
.SYNOPSIS
Inventories Exchange certificates and flags expiry risk.

.DESCRIPTION
Collects Exchange certificate metadata from one or more Exchange servers. Useful for hybrid mail flow reviews,
namespace planning, TLS readiness, and maintenance windows.

.EXAMPLE
.\Get-ExchangeCertificateInventory.ps1 -WarningDays 60
#>
[CmdletBinding()]
param(
    [string[]] $Server,

    [ValidateRange(1, 365)]
    [int] $WarningDays = 60,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'ExchangeCertificateInventory' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-ExchangeCertificate', 'Get-ExchangeServer') -Required | Out-Null

    $ExchangeServers = @(Get-ToolkitExchangeServer -Server $Server -Role All)
    $Report = foreach ($ExchangeServer in $ExchangeServers) {
        Get-ExchangeCertificate -Server $ExchangeServer.Name -ErrorAction Stop | ForEach-Object {
            $DaysToExpiry = [math]::Round(($_.NotAfter - (Get-Date)).TotalDays, 0)
            $CertificateStatus = if ($DaysToExpiry -lt 0) {
                'Expired'
            }
            elseif ($DaysToExpiry -le 14) {
                'Critical'
            }
            elseif ($DaysToExpiry -le $WarningDays) {
                'Warning'
            }
            else {
                'Valid'
            }

            [pscustomobject]@{
                ServerName         = $ExchangeServer.Name
                Thumbprint         = $_.Thumbprint
                Subject            = $_.Subject
                Issuer             = $_.Issuer
                Services           = ($_.Services -join ',')
                CertificateDomains = ($_.CertificateDomains -join '; ')
                NotBefore          = $_.NotBefore
                NotAfter           = $_.NotAfter
                DaysToExpiry       = $DaysToExpiry
                IsSelfSigned       = $_.IsSelfSigned
                HasPrivateKey      = $_.HasPrivateKey
                Status             = $CertificateStatus
                CheckedAt          = Get-Date
            }
        }
    }

    $Summary = @{
        ServersChecked = $ExchangeServers.Count
        Certificates   = @($Report).Count
        Valid          = @($Report | Where-Object Status -eq 'Valid').Count
        Warning        = @($Report | Where-Object Status -eq 'Warning').Count
        Critical       = @($Report | Where-Object Status -eq 'Critical').Count
        Expired        = @($Report | Where-Object Status -eq 'Expired').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'exchange-certificate-inventory.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Exchange Certificate Inventory' -Data $Report -Summary $Summary -FileName 'exchange-certificate-inventory.html'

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
