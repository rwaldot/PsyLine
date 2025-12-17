# Requires -Modules AWSPowerShell

function Send-S3File {
    param (
        [string]$FilePath,
        [string]$BucketName,
        [string]$Key,
        [string]$KmsKeyArn
    )

    # Ensure file exists
    if (-not (Test-Path $FilePath)) {
        throw "File not found: $FilePath"
    }

    # Upload with encryption
    Write-S3Object -BucketName $BucketName -Key $Key -File $FilePath -ServerSideEncryption aws:kms -ServerSideEncryptionKeyManagementServiceKeyId $KmsKeyArn -Force
    
    return "s3://$BucketName/$Key"
}

function Start-TranscriptionJob {
    param (
        [string]$FilePath,
        [hashtable]$Config,
        [string]$JobId # Unique ID for the job (e.g. MessageId-AttachmentId)
    )

    $bucketName = $Config.InputBucket
    $outputBucket = $Config.OutputBucket
    $kmsKeyArn = $Config.KmsKeyArn
    $vocabularyName = $Config.VocabularyName
    
    # 1. Upload to S3 (Internal detail now)
    $fileName = [System.IO.Path]::GetFileName($FilePath)
    $s3Key = "voicemails/$JobId/$fileName"
    
    Write-Log -Message "Uploading $fileName to S3 bucket $bucketName" -Level Debug -Scope "Transcription" -Feature "AWS"
    $s3Uri = Send-S3File -FilePath $FilePath -BucketName $bucketName -Key $s3Key -KmsKeyArn $kmsKeyArn

    # 2. Start Transcription
    $jobName = "transcribe-$JobId"
    $outputKey = "transcripts/$JobId/$fileName.json"

    Write-Log -Message "Starting AWS Transcription Job: $jobName" -Level Debug -Scope "Transcription" -Feature "AWS"

    $media = [Amazon.TranscribeService.Model.Media]@{
        MediaFileUri = $s3Uri
    }

    $settings = [Amazon.TranscribeService.Model.Settings]@{
        VocabularyName = $vocabularyName
    }

    Start-TRSTranscriptionJob -TranscriptionJobName $jobName `
                              -Media $media `
                              -Settings $settings `
                              -OutputBucketName $outputBucket `
                              -OutputKey $outputKey `
                              -LanguageCode "en-US" `
                              -OutputEncryptionKMSKeyId $kmsKeyArn

    # Return a context object that other functions can use
    return @{
        JobName = $jobName
        OutputBucket = $outputBucket
        OutputKey = $outputKey
        Provider = "AWS"
    }
}

function Get-TranscriptionJobStatus {
    param (
        [hashtable]$JobContext
    )

    $job = Get-TRSTranscriptionJob -TranscriptionJobName $JobContext.JobName
    
    # Map AWS status to generic status: "IN_PROGRESS", "COMPLETED", "FAILED"
    $status = $job.TranscriptionJobStatus.Value
    
    if ($status -eq "QUEUED") { return "IN_PROGRESS" }
    return $status
}

function Receive-TranscriptionResult {
    param (
        [hashtable]$JobContext
    )

    $tempFile = [System.IO.Path]::GetTempFileName()
    try {
        Read-S3Object -BucketName $JobContext.OutputBucket -Key $JobContext.OutputKey -File $tempFile
        $json = Get-Content -Path $tempFile -Raw | ConvertFrom-Json
        return $json.results.transcripts[0].transcript
    }
    finally {
        if (Test-Path $tempFile) { Remove-Item $tempFile -Force }
    }
}
