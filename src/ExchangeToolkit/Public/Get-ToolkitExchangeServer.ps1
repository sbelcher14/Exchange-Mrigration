function Get-ToolkitExchangeServer {
    [CmdletBinding()]
    param(
        [string[]] $Server,

        [ValidateSet('Mailbox', 'ClientAccess', 'Edge', 'All')]
        [string] $Role = 'Mailbox'
    )

    if ($Server) {
        foreach ($Name in $Server) {
            Get-ExchangeServer -Identity $Name -ErrorAction Stop
        }
        return
    }

    $Servers = Get-ExchangeServer -ErrorAction Stop
    if ($Role -eq 'All') {
        return $Servers
    }

    $Servers | Where-Object {
        $_.ServerRole -match $Role -or $_.IsMailboxServer -eq $true
    }
}
