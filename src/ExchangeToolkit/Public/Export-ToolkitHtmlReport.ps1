function Export-ToolkitHtmlReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Context,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $Title,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Data,

        [ValidateNotNull()]
        [hashtable] $Summary = @{},

        [Parameter(Mandatory)]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_.-]+\.html$')]
        [string] $FileName
    )

    $Path = Join-Path $Context.HtmlPath $FileName
    $Rows = @($Data)
    $Generated = Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'

    $Style = @'
<style>
body { font-family: Segoe UI, Arial, sans-serif; margin: 28px; color: #1f2933; }
h1 { font-size: 24px; margin-bottom: 4px; }
h2 { font-size: 18px; margin-top: 28px; }
.meta { color: #52616b; margin-bottom: 24px; }
table { border-collapse: collapse; width: 100%; font-size: 13px; }
th { background: #12355b; color: #fff; text-align: left; }
th, td { border: 1px solid #d9e2ec; padding: 8px; vertical-align: top; }
tr:nth-child(even) { background: #f7f9fb; }
.summary { max-width: 760px; margin-bottom: 24px; }
.status-pass { color: #136f38; font-weight: 600; }
.status-warn { color: #9a5b00; font-weight: 600; }
.status-fail { color: #a61b1b; font-weight: 600; }
</style>
'@

    $SummaryRows = foreach ($Key in $Summary.Keys) {
        [pscustomobject]@{
            Metric = $Key
            Value  = $Summary[$Key]
        }
    }

    $SummaryHtml = if (@($SummaryRows).Count -gt 0) {
        $SummaryRows | ConvertTo-Html -Fragment -PreContent '<h2>Summary</h2>' | Out-String
    }
    else {
        ''
    }

    $DataHtml = if ($Rows.Count -gt 0) {
        $Rows | ConvertTo-Html -Fragment -PreContent '<h2>Details</h2>' | Out-String
    }
    else {
        '<h2>Details</h2><p>No records returned.</p>'
    }

    $Html = @"
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>$Title</title>
$Style
</head>
<body>
<h1>$Title</h1>
<div class="meta">Generated $Generated | Run ID: $($Context.RunId)</div>
<div class="summary">
$SummaryHtml
</div>
$DataHtml
</body>
</html>
"@

    $Html | Set-Content -Path $Path -Encoding UTF8
    Write-ToolkitLog -Context $Context -Level INFO -Message "Exported HTML report [$FileName]." -Data @{
        path = $Path
        rows = $Rows.Count
    }

    return $Path
}
