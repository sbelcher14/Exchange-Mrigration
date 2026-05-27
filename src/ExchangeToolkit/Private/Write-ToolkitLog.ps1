function Write-ToolkitLog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Context,

        [Parameter(Mandatory)]
        [ValidateSet('INFO', 'WARN', 'ERROR', 'DEBUG')]
        [string] $Level,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $Message,

        [object] $Data
    )

    $Entry = [ordered]@{
        timestampUtc = (Get-Date).ToUniversalTime().ToString('o')
        level        = $Level
        operation    = $Context.OperationName
        runId        = $Context.RunId
        host         = $env:COMPUTERNAME
        message      = $Message
    }

    if ($PSBoundParameters.ContainsKey('Data')) {
        $Entry.data = $Data
    }

    $Json = $Entry | ConvertTo-Json -Compress -Depth 8
    Add-Content -Path $Context.LogFile -Value $Json -Encoding UTF8

    switch ($Level) {
        'WARN'  { Write-Warning $Message }
        'ERROR' { Write-Error $Message -ErrorAction Continue }
        'DEBUG' { Write-Verbose $Message }
        default { Write-Verbose $Message }
    }
}
