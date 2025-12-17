
function Start-TranscriptionJob {
    param (
        [string]$FilePath,
        [hashtable]$Config,
        [string]$JobId
    )

    $apiKey = $Config.OpenAiApiKey
    
    # Allow overriding the URL for on-prem/local deployments
    # Default to public API if not specified
    $baseUrl = if ($Config.OpenAiBaseUrl) { $Config.OpenAiBaseUrl } else { "https://api.openai.com/v1" }
    $url = "$baseUrl/audio/transcriptions"

    if (-not $apiKey -and $baseUrl -eq "https://api.openai.com/v1") {
        throw "OpenAiApiKey is required for OpenAI Whisper transcription."
    }

    # OpenAI Whisper API is synchronous, so we do the work here.
    # We need to use multipart/form-data
    
    $boundary = [System.Guid]::NewGuid().ToString()
    $LF = "`r`n"

    $fileBytes = [System.IO.File]::ReadAllBytes($FilePath)
    $fileName = [System.IO.Path]::GetFileName($FilePath)
    $fileContent = [System.Text.Encoding]::GetEncoding('iso-8859-1').GetString($fileBytes)

    Write-Log -Message "Sending audio to OpenAI Whisper API at $url" -Level Debug -Scope "Transcription" -Feature "OpenAI"

    $bodyLines = @(
        "--$boundary",
        "Content-Disposition: form-data; name=`"file`"; filename=`"$fileName`"",
        "Content-Type: application/octet-stream",
        "",
        $fileContent,
        "--$boundary",
        "Content-Disposition: form-data; name=`"model`"",
        "",
        "whisper-1",
        "--$boundary--"
    ) -join $LF

    try {
        $response = Invoke-RestMethod -Uri $url `
            -Method Post `
            -Headers @{
                "Authorization" = "Bearer $apiKey"
                "Content-Type"  = "multipart/form-data; boundary=$boundary"
            } `
            -Body $bodyLines
        
        # Return a context object with the result already available
        return @{
            Status = "COMPLETED"
            Transcript = $response.text
            Provider = "OpenAI"
            JobId = $JobId
        }
    }
    catch {
        Write-Error "OpenAI Whisper API failed: $_"
        return @{
            Status = "FAILED"
            Error = $_
            Provider = "OpenAI"
            JobId = $JobId
        }
    }
}

function Get-TranscriptionJobStatus {
    param (
        [hashtable]$JobContext
    )

    # Since it's synchronous, we just return the status we stored
    return $JobContext.Status
}

function Receive-TranscriptionResult {
    param (
        [hashtable]$JobContext
    )

    if ($JobContext.Status -ne "COMPLETED") {
        throw "Transcription is not completed."
    }

    return $JobContext.Transcript
}
