<#
.SYNOPSIS
Exports mailbox database status, mount state, size, backup age, and optional mailbox counts.

.DESCRIPTION
Use during daily operations, maintenance windows, and pre/post migration validation to confirm database health.
Mailbox counts are optional because they can be expensive in larger environments.

.EXAMPLE
.\Get-MailboxDatabaseStatus.ps1 -IncludeMailboxCount
#>
[CmdletBinding()]
param(
    [string[]] $Database,

    [switch] $IncludeMailboxCount,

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
$Context = New-ToolkitRunContext -OperationName 'MailboxDatabaseStatus' -OutputRoot $OutputRoot
$TranscriptStarted = $false

try {
    if ($EnableTranscript) {
        $TranscriptStarted = Start-ToolkitTranscript -Context $Context
    }

    Test-ToolkitCommand -Name @('Get-MailboxDatabase', 'Get-Mailbox') -Required | Out-Null

    $Databases = if ($Database) {
        foreach ($Name in $Database) {
            Get-MailboxDatabase -Identity $Name -Status -ErrorAction Stop
        }
    }
    else {
        Get-MailboxDatabase -Status -ErrorAction Stop
    }

    $Report = foreach ($Db in $Databases) {
        $MailboxCount = $null
        if ($IncludeMailboxCount) {
            $MailboxCount = @(Get-Mailbox -Database $Db.Identity -ResultSize Unlimited -ErrorAction SilentlyContinue).Count
        }

        $BackupAgeDays = if ($Db.LastFullBackup) {
            [math]::Round(((Get-Date) - $Db.LastFullBackup).TotalDays, 1)
        }
        else {
            $null
        }

        $Status = 'Healthy'
        if (-not $Db.Mounted) {
            $Status = 'Unmounted'
        }
        elseif ($BackupAgeDays -and $BackupAgeDays -gt 7) {
            $Status = 'BackupWarning'
        }

        [pscustomobject]@{
            DatabaseName                  = $Db.Name
            Server                        = $Db.Server
            Mounted                       = $Db.Mounted
            Recovery                      = $Db.Recovery
            CircularLoggingEnabled        = $Db.CircularLoggingEnabled
            DatabaseSizeGB                = ConvertTo-ToolkitGigabyte $Db.DatabaseSize
            AvailableNewMailboxSpaceGB    = ConvertTo-ToolkitGigabyte $Db.AvailableNewMailboxSpace
            LastFullBackup                = $Db.LastFullBackup
            LastIncrementalBackup         = $Db.LastIncrementalBackup
            BackupAgeDays                 = $BackupAgeDays
            MailboxCount                  = $MailboxCount
            Status                        = $Status
            CheckedAt                     = Get-Date
        }
    }

    $Summary = @{
        DatabasesChecked = @($Report).Count
        Mounted          = @($Report | Where-Object Mounted -eq $true).Count
        Unmounted        = @($Report | Where-Object Mounted -ne $true).Count
        BackupWarnings   = @($Report | Where-Object Status -eq 'BackupWarning').Count
    }

    $CsvPath = Export-ToolkitCsv -Context $Context -Data $Report -FileName 'mailbox-database-status.csv'
    $HtmlPath = Export-ToolkitHtmlReport -Context $Context -Title 'Mailbox Database Status' -Data $Report -Summary $Summary -FileName 'mailbox-database-status.html'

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
