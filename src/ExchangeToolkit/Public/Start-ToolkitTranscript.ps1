function Start-ToolkitTranscript {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Context
    )

    try {
        Start-Transcript -Path $Context.TranscriptPath -Force -ErrorAction Stop | Out-Null
        Write-ToolkitLog -Context $Context -Level INFO -Message 'Transcript logging started.'
        return $true
    }
    catch {
        Write-ToolkitLog -Context $Context -Level WARN -Message "Transcript logging could not be started: $($_.Exception.Message)"
        return $false
    }
}
