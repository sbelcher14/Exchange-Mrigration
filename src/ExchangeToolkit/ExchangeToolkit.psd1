@{
    RootModule        = 'ExchangeToolkit.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'b9b39964-7af2-4cde-82b7-1bb750c7418f'
    Author            = 'Exchange PowerShell Automation Toolkit Contributors'
    CompanyName       = 'Community'
    Copyright         = '(c) 2026. All rights reserved.'
    Description       = 'Reusable helpers for Exchange administration, reporting, and operational automation.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'Export-ToolkitCsv',
        'Export-ToolkitHtmlReport',
        'Get-ToolkitExchangeServer',
        'New-ToolkitRunContext',
        'Start-ToolkitTranscript',
        'Stop-ToolkitTranscript',
        'Test-ToolkitCommand',
        'Write-ToolkitLog'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('Exchange', 'Microsoft365', 'Hybrid', 'Infrastructure', 'PowerShell')
            ProjectUri = 'https://github.com/example/exchange-powershell-automation-toolkit'
        }
    }
}
