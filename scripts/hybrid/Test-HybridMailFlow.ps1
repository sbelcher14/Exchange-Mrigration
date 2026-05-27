<#
.SYNOPSIS
Validates core hybrid Exchange mail flow configuration.

.DESCRIPTION
Checks hybrid configuration, Office 365 send connector properties, receive connector posture, organization
relationships, and optional synthetic mail flow from an existing Exchange session. This script does not collect
or store credentials; connect to Exchange Online or on-premises Exchange through approved administrative methods.

.PARAMETER OnPremTargetEmailAddress
Optional address used with Test-Mailflow when synthetic validation is requested.

.PARAMETER RunSyntheticMailFlow
Runs Test-Mailflow when the command and target address are available.

.EXAMPLE
.\Test-HybridMailFlow.ps1 -RunSyntheticMailFlow -OnPremTargetEmailAddress monitor-mailbox@example.com
#>
[CmdletBinding()]
param(
    [ValidatePattern('^[^@\s]+@[^@\s]+\.[^@\s]+$')]
    [string] $OnPremTargetEmailAddress,

    [switch] $RunSyntheticMailFlow,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'HybridMailFlowValidation' -OutputRoot $OutputRoot
$TranscriptStarted = $false

function New-HybridCheckResult {
    param(
        [string] $CheckName,
        [ValidateSet('Pass', 'Warn', 'Fail', 'Info')]
        [string] $Result,
        [string] $Details
    )

    [pscustomobject]@{
        CheckName = $CheckName
        Result    = $Result
        Details   = $Details
        CheckedAt = Get-Date
    }
}

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-HybridConfiguration', 'Get-SendConnector', 'Get-ReceiveConnector') -Required | Out-Null

    $Checks = New-Object System.Collections.Generic.List[object]
    $HybridConfiguration = Get-HybridConfiguration -ErrorAction SilentlyContinue

    if ($HybridConfiguration) {
        $Checks.Add((New-HybridCheckResult -CheckName 'Hybrid Configuration' -Result 'Pass' -Details "Domains: $($HybridConfiguration.Domains -join '; '); Features: $($HybridConfiguration.Features -join ',')"))
    }
    else {
        $Checks.Add((New-HybridCheckResult -CheckName 'Hybrid Configuration' -Result 'Fail' -Details 'No Hybrid Configuration object was returned. Confirm hybrid is expected for this organization.'))
    }

    $HybridSendConnectors = @(Get-SendConnector -ErrorAction Stop | Where-Object { $_.Name -match 'Office 365|O365|Hybrid|Outbound to' })
    if ($HybridSendConnectors.Count -eq 0) {
        $Checks.Add((New-HybridCheckResult -CheckName 'Hybrid Send Connector' -Result 'Fail' -Details 'No likely hybrid send connector was found by name pattern.'))
    }
    else {
        foreach ($Connector in $HybridSendConnectors) {
            $Result = if ($Connector.RequireTLS) { 'Pass' } else { 'Warn' }
            $Checks.Add((New-HybridCheckResult -CheckName "Send Connector: $($Connector.Name)" -Result $Result -Details "RequireTLS=$($Connector.RequireTLS); TlsAuthLevel=$($Connector.TlsAuthLevel); AddressSpaces=$($Connector.AddressSpaces -join '; ')"))
        }
    }

    $ReceiveConnectors = @(Get-ReceiveConnector -ErrorAction Stop | Where-Object { $_.PermissionGroups -match 'AnonymousUsers' -and $_.Bindings -match ':25' })
    foreach ($Connector in $ReceiveConnectors) {
        $Result = if ($Connector.RemoteIPRanges.Count -gt 0) { 'Info' } else { 'Warn' }
        $Checks.Add((New-HybridCheckResult -CheckName "Receive Connector: $($Connector.Identity)" -Result $Result -Details "PermissionGroups=$($Connector.PermissionGroups -join ','); RemoteIPRanges=$($Connector.RemoteIPRanges.Count); ProtocolLogging=$($Connector.ProtocolLoggingLevel)"))
    }

    if (Get-Command -Name Get-OrganizationRelationship -ErrorAction SilentlyContinue) {
        $Relationships = @(Get-OrganizationRelationship -ErrorAction SilentlyContinue)
        $Checks.Add((New-HybridCheckResult -CheckName 'Organization Relationships' -Result 'Info' -Details "Relationships found: $($Relationships.Count)"))
    }

    if (Get-Command -Name Get-IntraOrganizationConnector -ErrorAction SilentlyContinue) {
        $IntraOrgConnectors = @(Get-IntraOrganizationConnector -ErrorAction SilentlyContinue)
        $Checks.Add((New-HybridCheckResult -CheckName 'Intra-Organization Connectors' -Result 'Info' -Details "Connectors found: $($IntraOrgConnectors.Count)"))
    }

    if ($RunSyntheticMailFlow) {
        if (-not $OnPremTargetEmailAddress) {
            $Checks.Add((New-HybridCheckResult -CheckName 'Synthetic Mail Flow' -Result 'Warn' -Details 'RunSyntheticMailFlow was specified without OnPremTargetEmailAddress.'))
        }
        elseif (Get-Command -Name Test-Mailflow -ErrorAction SilentlyContinue) {
            $Mailflow = Test-Mailflow -TargetEmailAddress $OnPremTargetEmailAddress -ErrorAction SilentlyContinue
            $Result = if ($Mailflow.TestMailflowResult -eq 'Success') { 'Pass' } else { 'Warn' }
            $Checks.Add((New-HybridCheckResult -CheckName 'Synthetic Mail Flow' -Result $Result -Details "Target=$OnPremTargetEmailAddress; Result=$($Mailflow.TestMailflowResult); MessageLatency=$($Mailflow.MessageLatencyTime)"))
        }
        else {
            $Checks.Add((New-HybridCheckResult -CheckName 'Synthetic Mail Flow' -Result 'Warn' -Details 'Test-Mailflow is not available in this session.'))
        }
    }

    $Report = $Checks.ToArray()
    $Summary = @{
        Checks = @($Report).Count
        Pass   = @($Report | Where-Object Result -eq 'Pass').Count
        Warn   = @($Report | Where-Object Result -eq 'Warn').Count
        Fail   = @($Report | Where-Object Result -eq 'Fail').Count
        Info   = @($Report | Where-Object Result -eq 'Info').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'hybrid-mail-flow-validation.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Hybrid Mail Flow Validation' -Data $Report -Summary $Summary -FileName 'hybrid-mail-flow-validation.html'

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
