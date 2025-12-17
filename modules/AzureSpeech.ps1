# Requires -Modules AWSPowerShell

function Start-TranscriptionJob {
    param (
        [string]$FilePath,
        [hashtable]$Config,
        [string]$JobId
    )

    $region = $Config.AzureSpeechRegion
    $key = $Config.AzureSpeechKey
    $bucketName = $Config.InputBucket
    $kmsKeyArn = $Config.KmsKeyArn

    if (-not $region -or -not $key) {
        throw "AzureSpeechRegion and AzureSpeechKey are required for Azure transcription."
    }

    # 1. Upload to S3 (Using S3 as intermediate storage since we have it)
    # We need a publicly accessible URL or a SAS/Presigned URL for Azure to read.
    
    $fileName = [System.IO.Path]::GetFileName($FilePath)
    $s3Key = "voicemails/$JobId/$fileName"
    
    # Upload
    Write-Log -Message "Uploading $fileName to S3 for Azure access" -Level Debug -Scope "Transcription" -Feature "Azure"
    Write-S3Object -BucketName $bucketName -Key $s3Key -File $FilePath -Force

    # Generate Presigned URL (valid for 24 hours)
    $s3Uri = Get-S3PreSignedURL -BucketName $bucketName -Key $s3Key -Expires (Get-Date).AddHours(24) -Verb Get

    # 2. Start Azure Batch Transcription
    $url = "https://$region.api.cognitive.microsoft.com/speechtotext/v3.1/transcriptions"
    
    Write-Log -Message "Starting Azure Batch Transcription at $url" -Level Debug -Scope "Transcription" -Feature "Azure"
    
    $body = @{
        contentUrls = @($s3Uri)
        locale = "en-US"
        displayName = "Transcription-$JobId"
        properties = @{
            diarizationEnabled = $false
            wordLevelTimestampsEnabled = $false
            punctuationMode = "DictatedAndAutomatic"
            profanityFilterMode = "Masked"
        }
    } | ConvertTo-Json -Depth 5

    try {
        $response = Invoke-RestMethod -Uri $url `
            -Method Post `
            -Headers @{
                "Ocp-Apim-Subscription-Key" = $key
                "Content-Type" = "application/json"
            } `
            -Body $body
        
        return @{
            JobUrl = $response.self
            Provider = "Azure"
            Region = $region
            Key = $key
            JobId = $JobId
        }
    }
    catch {
        Write-Error "Azure Speech API failed: $_"
        throw $_
    }
}

function Get-TranscriptionJobStatus {
    param (
        [hashtable]$JobContext
    )

    try {
        $response = Invoke-RestMethod -Uri $JobContext.JobUrl `
            -Method Get `
            -Headers @{
                "Ocp-Apim-Subscription-Key" = $JobContext.Key
            }
        
        $status = $response.status
        
        switch ($status) {
            "Succeeded" { return "COMPLETED" }
            "Failed" { return "FAILED" }
            "Running" { return "IN_PROGRESS" }
            "NotStarted" { return "IN_PROGRESS" }
            Default { return "IN_PROGRESS" }
        }
    }
    catch {
        Write-Error "Failed to get Azure job status: $_"
        return "FAILED"
    }
}

function Receive-TranscriptionResult {
    param (
        [hashtable]$JobContext
    )

    # 1. Get the files link from the job
    $jobResponse = Invoke-RestMethod -Uri $JobContext.JobUrl `
        -Method Get `
        -Headers @{
            "Ocp-Apim-Subscription-Key" = $JobContext.Key
        }

    $filesUrl = $jobResponse.links.files

    # 2. Get the list of files
    $filesResponse = Invoke-RestMethod -Uri $filesUrl `
        -Method Get `
        -Headers @{
            "Ocp-Apim-Subscription-Key" = $JobContext.Key
        }

    # 3. Find the transcription result
    $transcriptFile = $filesResponse.values | Where-Object { $_.kind -eq "Transcription" } | Select-Object -First 1
    
    if (-not $transcriptFile) {
        throw "No transcription file found in Azure response."
    }

    # 4. Download the content
    $contentUrl = $transcriptFile.links.contentUrl
    $resultJson = Invoke-RestMethod -Uri $contentUrl -Method Get
    
    # 5. Extract text
    # Azure returns combinedRecognizedPhrases
    return $resultJson.combinedRecognizedPhrases[0].display
}
