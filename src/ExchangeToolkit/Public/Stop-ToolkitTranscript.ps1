function Stop-ToolkitTranscript {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Context
    )

    try {
        Stop-Transcript -ErrorAction Stop | Out-Null
        Write-ToolkitLog -Context $Context -Level INFO -Message 'Transcript logging stopped.'
    }
    catch {
        Write-ToolkitLog -Context $Context -Level WARN -Message "Transcript logging could not be stopped cleanly: $($_.Exception.Message)"
    }
}
