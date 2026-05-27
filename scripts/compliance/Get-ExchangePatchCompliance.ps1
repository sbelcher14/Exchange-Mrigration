<#
.SYNOPSIS
Reports Exchange server version and optional Windows security update compliance.

.DESCRIPTION
Inventory-focused patch compliance script for Exchange 2016/2019 operations. Exchange CU/SU validation should be
confirmed against the organization's approved patch baseline and Microsoft release notes before production changes.

.EXAMPLE
.\Get-ExchangePatchCompliance.ps1 -ExpectedAdminDisplayVersion 'Version 15.2 (Build 1258.12)' -SecurityUpdateKb KB5036401
#>
[CmdletBinding()]
param(
    [string[]] $Server,

    [ValidateNotNullOrEmpty()]
    [string] $ExpectedAdminDisplayVersion,

    [ValidatePattern('^KB\d{6,8}$')]
    [string] $SecurityUpdateKb,

    [switch] $CheckSecurityUpdate,

    [switch] $EnableTranscript,

    [ValidateNotNullOrEmpty()]
    [string] $OutputRoot = (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'output')
)

$RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
Import-Module $ModulePath -Force -ErrorAction Stop
$Context = New-ToolkitRunContext -OperationName 'ExchangePatchCompliance' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-ExchangeServer') -Required | Out-Null

    $ExchangeServers = @(Get-ToolkitExchangeServer -Server $Server -Role All)
    $Report = foreach ($ExchangeServer in $ExchangeServers) {
        $VersionCompliant = $null
        if ($ExpectedAdminDisplayVersion) {
            $VersionCompliant = ($ExchangeServer.AdminDisplayVersion.ToString() -eq $ExpectedAdminDisplayVersion)
        }

        $SecurityUpdateInstalled = $null
        $SecurityUpdateNotes = 'Not checked'
        if ($CheckSecurityUpdate -and $SecurityUpdateKb) {
            try {
                $HotFix = Invoke-Command -ComputerName $ExchangeServer.Name -ScriptBlock {
                    param([string] $Kb)
                    Get-HotFix -Id $Kb -ErrorAction Stop
                } -ArgumentList $SecurityUpdateKb -ErrorAction Stop

                $SecurityUpdateInstalled = [bool] $HotFix
                $SecurityUpdateNotes = "InstalledOn=$($HotFix.InstalledOn)"
            }
            catch {
                $SecurityUpdateInstalled = $false
                $SecurityUpdateNotes = $_.Exception.Message
            }
        }

        $ComplianceStatus = 'InventoryOnly'
        if ($ExpectedAdminDisplayVersion -and $VersionCompliant -eq $false) {
            $ComplianceStatus = 'VersionDrift'
        }
        elseif ($CheckSecurityUpdate -and $SecurityUpdateKb -and $SecurityUpdateInstalled -eq $false) {
            $ComplianceStatus = 'MissingSecurityUpdate'
        }
        elseif ($ExpectedAdminDisplayVersion -or ($CheckSecurityUpdate -and $SecurityUpdateKb)) {
            $ComplianceStatus = 'Compliant'
        }

        [pscustomobject]@{
            ServerName                  = $ExchangeServer.Name
            Site                        = $ExchangeServer.Site
            Edition                     = $ExchangeServer.Edition
            ServerRole                  = $ExchangeServer.ServerRole
            AdminDisplayVersion         = $ExchangeServer.AdminDisplayVersion
            ExpectedAdminDisplayVersion = $ExpectedAdminDisplayVersion
            VersionCompliant            = $VersionCompliant
            SecurityUpdateKb            = $SecurityUpdateKb
            SecurityUpdateInstalled     = $SecurityUpdateInstalled
            SecurityUpdateNotes         = $SecurityUpdateNotes
            ComplianceStatus            = $ComplianceStatus
            CheckedAt                   = Get-Date
        }
    }

    $Summary = @{
        ServersChecked        = @($Report).Count
        Compliant             = @($Report | Where-Object ComplianceStatus -eq 'Compliant').Count
        VersionDrift          = @($Report | Where-Object ComplianceStatus -eq 'VersionDrift').Count
        MissingSecurityUpdate = @($Report | Where-Object ComplianceStatus -eq 'MissingSecurityUpdate').Count
        InventoryOnly         = @($Report | Where-Object ComplianceStatus -eq 'InventoryOnly').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'exchange-patch-compliance.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Exchange Patch Compliance' -Data $Report -Summary $Summary -FileName 'exchange-patch-compliance.html'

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
