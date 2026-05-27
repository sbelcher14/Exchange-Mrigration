function Test-ToolkitCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string[]] $Name,

        [switch] $Required
    )

    $Missing = foreach ($CommandName in $Name) {
        if (-not (Get-Command -Name $CommandName -ErrorAction SilentlyContinue)) {
            $CommandName
        }
    }

    if ($Missing -and $Required) {
        throw "Required command(s) not available in this session: $($Missing -join ', '). Run from Exchange Management Shell, RSAT, or an approved remote PowerShell session."
    }

    return -not $Missing
}
