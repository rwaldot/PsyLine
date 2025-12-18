# Requires -Modules AWSPowerShell

function Invoke-Extraction {
    param (
        [string]$Transcript,
        [hashtable]$Config,
        [string]$AccessToken # Ignored for AWS
    )

    $modelId = $Config.AwsBedrockModelId
    $region = $Config.AwsRegion

    if (-not $modelId) {
        throw "AwsBedrockModelId is required for AWS extraction."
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

    # Construct payload for Claude 3 (Anthropic) models
    # This is the most likely choice for this task on Bedrock
    $payload = @{
        anthropic_version = "bedrock-2023-05-31"
        max_tokens = 1000
        messages = @(
            @{
                role = "user"
                content = $prompt
            }
        )
        temperature = 0
    }

    $jsonPayload = $payload | ConvertTo-Json -Depth 5
    
    # Convert string to MemoryStream for the cmdlet
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($jsonPayload)
    $memoryStream = [System.IO.MemoryStream]::new($bytes)

    Write-Log -Message "Invoking AWS Bedrock Model ($modelId)" -Level Debug -Scope "Extraction" -Feature "AWS"

    try {
        $response = Invoke-BEDRuntimeModel -ModelId $modelId -Body $memoryStream -ContentType "application/json" -Accept "application/json" -Region $region
        
        # Read response stream
        $reader = [System.IO.StreamReader]::new($response.Body)
        $responseBody = $reader.ReadToEnd()
        
        Write-Log -Message "AWS Bedrock response received. Length: $($responseBody.Length)" -Level Debug -Scope "Extraction" -Feature "AWS"

        $responseJson = $responseBody | ConvertFrom-Json
        
        # Parse content from Claude response structure
        $content = $responseJson.content[0].text

        # Validate JSON
        try {
            # Extract JSON from content if there's extra text (though we asked for ONLY JSON)
            if ($content -match '\{[\s\S]*\}') {
                $content = $matches[0]
            }
            
            $json = $content | ConvertFrom-Json
            
            # Validate Phone Number
            if (-not (Test-PhoneNumber -Number $json.callbackNumber)) {
                Write-Log -Message "Invalid phone number format: $($json.callbackNumber). Setting to null." -Level Warning -Scope "Extraction" -Feature "AWS"
                $json.callbackNumber = $null
            }

            return $json
        }
        catch {
            Write-Log -Message "AWS Bedrock returned invalid JSON. Retrying..." -Level Warning -Scope "Extraction" -Feature "AWS"
            throw "Invalid JSON received from AWS Bedrock"
        }
    }
    catch {
        Write-Log -Message "AWS Bedrock API call failed: $_" -Level Error -Scope "Extraction" -Feature "AWS"
        throw
    }
}

function Test-PhoneNumber {
    param ([string]$Number)
    if ([string]::IsNullOrWhiteSpace($Number)) { return $false }
    return $Number -match '^\+?1?\s*\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}$'
}
