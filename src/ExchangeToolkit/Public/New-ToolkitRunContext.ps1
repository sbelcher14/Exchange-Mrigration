function New-ToolkitRunContext {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]{2,80}$')]
        [string] $OperationName,

        [ValidateNotNullOrEmpty()]
        [string] $OutputRoot = (Join-Path (Get-Location) 'output')
    )

    $Timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $RunId = '{0}-{1}' -f $OperationName, $Timestamp
    $RunPath = Join-Path $OutputRoot $RunId
    $LogPath = Join-Path $RunPath 'logs'
    $CsvPath = Join-Path $RunPath 'csv'
    $HtmlPath = Join-Path $RunPath 'html'

    foreach ($Path in @($RunPath, $LogPath, $CsvPath, $HtmlPath)) {
        $null = New-Item -Path $Path -ItemType Directory -Force
    }

    $Context = [pscustomobject]@{
        OperationName  = $OperationName
        RunId          = $RunId
        RunPath        = (Resolve-Path -Path $RunPath).Path
        LogPath        = (Resolve-Path -Path $LogPath).Path
        CsvPath        = (Resolve-Path -Path $CsvPath).Path
        HtmlPath       = (Resolve-Path -Path $HtmlPath).Path
        LogFile        = Join-Path $LogPath "$RunId.jsonl"
        TranscriptPath = Join-Path $LogPath "$RunId.transcript.txt"
        StartedAt      = Get-Date
    }

    Write-ToolkitLog -Context $Context -Level INFO -Message "Started toolkit run [$RunId]."
    return $Context
}
