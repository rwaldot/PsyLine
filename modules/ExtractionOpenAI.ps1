function Invoke-Extraction {
    param (
        [string]$Transcript,
        [hashtable]$Config,
        [string]$AccessToken # Ignored for OpenAI
    )

    $apiKey = $Config.OpenAiApiKey
    $baseUrl = if ($Config.OpenAiBaseUrl) { $Config.OpenAiBaseUrl } else { "https://api.openai.com/v1" }
    $model = if ($Config.OpenAiModel) { $Config.OpenAiModel } else { "gpt-4" }
    
    if (-not $apiKey -and $baseUrl -eq "https://api.openai.com/v1") {
        throw "OpenAiApiKey is required for OpenAI extraction."
    }

    $prompt = @"
You are a medical assistant. Extract the following information from the voicemail transcript below.
Return ONLY a JSON object with these keys:
- patientName (string, null if not explicitly stated)
- patientDOB (string, format YYYY-MM-DD, null if missing or ambiguous)
- callbackNumber (string, normalized US format, null if missing)
- requestType (string, e.g., "Refill", "Appointment", "Question", "Other")
- medications (array of strings)
- summary (string, max 20 words)
- confidence (number, 0-1)
- needsReview (boolean)

Transcript:
$Transcript
"@

    $url = "$baseUrl/chat/completions"
    
    $body = @{
        model = $model
        messages = @(
            @{
                role = "system"
                content = "You are a helpful assistant that outputs JSON."
            },
            @{
                role = "user"
                content = $prompt
            }
        )
        temperature = 0
    }

    $headers = @{
        "Content-Type"  = "application/json"
    }
    if ($apiKey) {
        $headers["Authorization"] = "Bearer $apiKey"
    }

    Write-Log -Message "Invoking OpenAI Chat API ($model)" -Level Debug -Scope "Extraction" -Feature "OpenAI"

    try {
        $response = Invoke-RestMethod -Uri $url -Method Post -Headers $headers -Body ($body | ConvertTo-Json -Depth 5) -ErrorAction Stop
        
        $content = $response.choices[0].message.content
        
        Write-Log -Message "OpenAI response received. Length: $($content.Length)" -Level Debug -Scope "Extraction" -Feature "OpenAI"

        # Validate JSON
        try {
            $json = $content | ConvertFrom-Json
            
            # Validate Phone Number
            if (-not (Test-PhoneNumber -Number $json.callbackNumber)) {
                Write-Log -Message "Invalid phone number format: $($json.callbackNumber). Setting to null." -Level Warning -Scope "Extraction" -Feature "OpenAI"
                $json.callbackNumber = $null
            }

            return $json
        }
        catch {
            Write-Log -Message "OpenAI returned invalid JSON. Retrying..." -Level Warning -Scope "Extraction" -Feature "OpenAI"
            throw "Invalid JSON received from OpenAI"
        }
    }
    catch {
        Write-Log -Message "OpenAI API call failed: $_" -Level Error -Scope "Extraction" -Feature "OpenAI"
        throw
    }
}

function Test-PhoneNumber {
    param ([string]$Number)
    if ([string]::IsNullOrWhiteSpace($Number)) { return $false }
    return $Number -match '^\+?1?\s*\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}$'
}
