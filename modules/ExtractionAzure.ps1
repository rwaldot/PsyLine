function Invoke-Extraction {
    param (
        [string]$Transcript,
        [hashtable]$Config,
        [string]$AccessToken # Ignored for Azure
    )

    $endpoint = $Config.AzureOpenAiEndpoint
    $apiKey = $Config.AzureOpenAiKey
    $deployment = $Config.AzureOpenAiDeployment
    $apiVersion = "2023-05-15" # Or configurable

    if (-not $endpoint -or -not $apiKey -or -not $deployment) {
        throw "AzureOpenAiEndpoint, AzureOpenAiKey, and AzureOpenAiDeployment are required for Azure extraction."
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

    $url = "$endpoint/openai/deployments/$deployment/chat/completions?api-version=$apiVersion"
    
    $body = @{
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
        "api-key" = $apiKey
    }

    Write-Log -Message "Invoking Azure OpenAI API ($deployment)" -Level Debug -Scope "Extraction" -Feature "Azure"

    try {
        $response = Invoke-RestMethod -Uri $url -Method Post -Headers $headers -Body ($body | ConvertTo-Json -Depth 5) -ErrorAction Stop
        
        $content = $response.choices[0].message.content
        
        Write-Log -Message "Azure OpenAI response received. Length: $($content.Length)" -Level Debug -Scope "Extraction" -Feature "Azure"

        # Validate JSON
        try {
            $json = $content | ConvertFrom-Json
            
            # Validate Phone Number
            if (-not (Test-PhoneNumber -Number $json.callbackNumber)) {
                Write-Log -Message "Invalid phone number format: $($json.callbackNumber). Setting to null." -Level Warning -Scope "Extraction" -Feature "Azure"
                $json.callbackNumber = $null
            }

            return $json
        }
        catch {
            Write-Log -Message "Azure OpenAI returned invalid JSON. Retrying..." -Level Warning -Scope "Extraction" -Feature "Azure"
            throw "Invalid JSON received from Azure OpenAI"
        }
    }
    catch {
        Write-Log -Message "Azure OpenAI API call failed: $_" -Level Error -Scope "Extraction" -Feature "Azure"
        throw
    }
}

function Test-PhoneNumber {
    param ([string]$Number)
    if ([string]::IsNullOrWhiteSpace($Number)) { return $false }
    return $Number -match '^\+?1?\s*\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}$'
}
