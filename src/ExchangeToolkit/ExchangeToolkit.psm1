$Public = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public/*.ps1') -ErrorAction SilentlyContinue)
$Private = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private/*.ps1') -ErrorAction SilentlyContinue)

foreach ($Import in @($Private + $Public)) {
    try {
        . $Import.FullName
    }
    catch {
        throw "Failed to import function [$($Import.FullName)]: $($_.Exception.Message)"
    }
}

$ExportedFunctions = @($Public.BaseName + 'Write-ToolkitLog')
Export-ModuleMember -Function $ExportedFunctions
