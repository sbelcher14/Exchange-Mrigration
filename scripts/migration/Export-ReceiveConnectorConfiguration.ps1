<#
.SYNOPSIS
Exports Receive Connector configuration and optionally generates a review-first migration script template.

.DESCRIPTION
This script supports Exchange server replacement and hybrid coexistence projects. The generated migration script is
intentionally conservative: it recreates connector shape but still requires engineering review for relay ranges,
certificates, bindings, and anonymous permissions before production execution.

.PARAMETER Server
Source Exchange server names to inventory.

.PARAMETER GenerateMigrationTemplate
Creates a New-ReceiveConnector/Set-ReceiveConnector template in the run folder.

.PARAMETER TargetServerPlaceholder
Placeholder name used in generated migration templates.

.EXAMPLE
.\Export-ReceiveConnectorConfiguration.ps1 -Server EXCH01 -GenerateMigrationTemplate -TargetServerPlaceholder EXCH03
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string[]] $Server,

    [switch] $GenerateMigrationTemplate,

    [ValidateNotNullOrEmpty()]
    [string] $TargetServerPlaceholder = 'TARGET-EXCHANGE-SERVER',

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

function ConvertTo-SingleQuotedLiteral {
    param([AllowNull()][string] $Value)

    if ($null -eq $Value) {
        return "''"
    }

    return "'$($Value -replace "'", "''")'"
}

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'ReceiveConnectorExport' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-ReceiveConnector') -Required | Out-Null

    $Connectors = foreach ($SourceServer in $Server) {
        Get-ReceiveConnector -Server $SourceServer -ErrorAction Stop
    }

    $Report = foreach ($Connector in $Connectors) {
        [pscustomobject]@{
            SourceServer         = $Connector.Server
            Identity             = $Connector.Identity
            Name                 = $Connector.Name
            TransportRole        = $Connector.TransportRole
            Bindings             = ($Connector.Bindings -join '; ')
            RemoteIPRanges       = ($Connector.RemoteIPRanges -join '; ')
            AuthMechanism        = ($Connector.AuthMechanism -join ',')
            PermissionGroups     = ($Connector.PermissionGroups -join ',')
            Enabled              = $Connector.Enabled
            ProtocolLoggingLevel = $Connector.ProtocolLoggingLevel
            TlsCertificateName   = $Connector.TlsCertificateName
            Banner               = $Connector.Banner
            MaxMessageSize       = $Connector.MaxMessageSize
            MigrationNote        = if ($Connector.PermissionGroups -match 'AnonymousUsers') { 'Review anonymous relay scope before migration' } else { 'Standard review' }
            CheckedAt            = Get-Date
        }
    }

    $TemplatePath = $null
    if ($GenerateMigrationTemplate) {
        $TemplatePath = Join-Path $Context.RunPath 'recreate-receive-connectors.review-before-run.ps1'
        $Lines = @(
            '<#',
            'Generated Receive Connector migration template.',
            'Review bindings, remote IP ranges, TLS certificate names, relay permissions, and connector ownership before execution.',
            '#>',
            '[CmdletBinding(SupportsShouldProcess)]',
            'param()',
            ''
        )

        foreach ($Connector in $Report) {
            $Bindings = "@($((($Connector.Bindings -split '; ') | ForEach-Object { ConvertTo-SingleQuotedLiteral $_ }) -join ', '))"
            $RemoteRanges = "@($((($Connector.RemoteIPRanges -split '; ') | ForEach-Object { ConvertTo-SingleQuotedLiteral $_ }) -join ', '))"
            $NameLiteral = ConvertTo-SingleQuotedLiteral $Connector.Name
            $TargetLiteral = ConvertTo-SingleQuotedLiteral $TargetServerPlaceholder

            $Lines += @(
                "",
                "# Source connector: $($Connector.Identity)",
                "if (`$PSCmdlet.ShouldProcess($TargetLiteral, 'Create receive connector $($Connector.Name)')) {",
                "    New-ReceiveConnector -Name $NameLiteral -Server $TargetLiteral -TransportRole '$($Connector.TransportRole)' -Usage Custom -Bindings $Bindings -RemoteIPRanges $RemoteRanges",
                "    Set-ReceiveConnector -Identity `"$TargetServerPlaceholder\$($Connector.Name)`" -AuthMechanism '$($Connector.AuthMechanism)' -PermissionGroups '$($Connector.PermissionGroups)' -ProtocolLoggingLevel '$($Connector.ProtocolLoggingLevel)'",
                "}"
            )
        }

        $Lines | Set-Content -Path $TemplatePath -Encoding UTF8
        Write-ToolkitLog -Context $Context -Level WARN -Message 'Generated receive connector migration template. Review before running in production.' -Data @{ path = $TemplatePath }
    }

    $Summary = @{
        SourceServers       = @($Server).Count
        ConnectorsExported  = @($Report).Count
        AnonymousConnectors = @($Report | Where-Object PermissionGroups -match 'AnonymousUsers').Count
        TemplateGenerated   = [bool] $TemplatePath
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'receive-connector-configuration.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Receive Connector Configuration' -Data $Report -Summary $Summary -FileName 'receive-connector-configuration.html'

    [pscustomobject]@{
        RunId             = $Context.RunId
        CsvReport         = $CsvPath
        HtmlReport        = $HtmlPath
        MigrationTemplate = $TemplatePath
        Summary           = $Summary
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
