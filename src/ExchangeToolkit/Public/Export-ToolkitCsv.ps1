function Export-ToolkitCsv {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Context,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Data,

        [Parameter(Mandatory)]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_.-]+\.csv$')]
        [string] $FileName
    )

    $Path = Join-Path $Context.CsvPath $FileName
    $Rows = @($Data)

    if ($Rows.Count -eq 0) {
        'No records returned' | Set-Content -Path $Path -Encoding UTF8
    }
    else {
        $Rows | Export-Csv -Path $Path -NoTypeInformation -Encoding UTF8
    }

    Write-ToolkitLog -Context $Context -Level INFO -Message "Exported CSV report [$FileName]." -Data @{
        path = $Path
        rows = $Rows.Count
    }

    return $Path
}
