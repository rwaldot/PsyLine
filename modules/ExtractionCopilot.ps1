function Invoke-Extraction {
    param (
        [string]$Transcript,
        [hashtable]$Config,
        [string]$AccessToken
    )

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

    $uri = "https://graph.microsoft.com/beta/chat/completions" # Hypothetical endpoint for Copilot Chat API interaction via Graph
    # Note: The actual Graph API for Copilot might differ as it's in preview/beta. 
    # Assuming a standard chat completion structure for this example.
    
    $body = @{
        messages = @(
            @{
                role = "user"
                content = $prompt
            }
        )
        temperature = 0
    }

    # Reuse the robust Graph request function if possible, or implement similar logic
    # For now, simple implementation
    $headers = @{
        "Authorization" = "Bearer $AccessToken"
        "Content-Type"  = "application/json"
    }

    Write-Log -Message "Invoking Copilot Chat API" -Level Debug -Scope "Extraction" -Feature "Copilot"

    try {
        $response = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body ($body | ConvertTo-Json) -ErrorAction Stop
        
        # Parse response content - assuming standard OpenAI-like format or Graph specific
        $content = $response.choices[0].message.content
        
        Write-Log -Message "Copilot response received. Length: $($content.Length)" -Level Debug -Scope "Extraction" -Feature "Copilot"

        # Validate JSON
        try {
            $json = $content | ConvertFrom-Json
            
            # Validate Phone Number
            if (-not (Test-PhoneNumber -Number $json.callbackNumber)) {
                Write-Log -Message "Invalid phone number format: $($json.callbackNumber). Setting to null." -Level Warning -Scope "Extraction" -Feature "Copilot"
                $json.callbackNumber = $null
            }

            return $json
        }
        catch {
            # Retry logic for JSON fix could go here
            Write-Log -Message "Copilot returned invalid JSON. Retrying..." -Level Warning -Scope "Extraction" -Feature "Copilot"
            # Simple retry with "Fix JSON" prompt could be added
            throw "Invalid JSON received from Copilot"
        }
    }
    catch {
        Write-Log -Message "Copilot API call failed: $_" -Level Error -Scope "Extraction" -Feature "Copilot"
        throw
    }
}

function Test-PhoneNumber {
    param ([string]$Number)
    if ([string]::IsNullOrWhiteSpace($Number)) { return $false }
    return $Number -match '^\+?1?\s*\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}$'
}
