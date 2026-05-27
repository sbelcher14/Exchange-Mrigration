Describe 'ExchangeToolkit module' {
    BeforeAll {
        $RepositoryRoot = Split-Path -Parent $PSScriptRoot
        $ModulePath = Join-Path $RepositoryRoot 'src/ExchangeToolkit/ExchangeToolkit.psd1'
        Import-Module $ModulePath -Force
    }

    It 'exports expected helper functions' {
        $ExpectedFunctions = @(
            'Export-ToolkitCsv',
            'Export-ToolkitHtmlReport',
            'Get-ToolkitExchangeServer',
            'New-ToolkitRunContext',
            'Start-ToolkitTranscript',
            'Stop-ToolkitTranscript',
            'Test-ToolkitCommand',
            'Write-ToolkitLog'
        )

        $ExportedFunctions = (Get-Command -Module ExchangeToolkit).Name
        foreach ($FunctionName in $ExpectedFunctions) {
            $ExportedFunctions | Should -Contain $FunctionName
        }
    }
}
