# Main Orchestration Script
param(
    [string]$ConfigPath = "c:\Code\PsyLine\config\config.psd1"
)

# Load Config
$config = Import-PowerShellDataFile -Path $ConfigPath

# Load Modules
Import-Module "c:\Code\PsyLine\modules\Logging.ps1" -Force
Import-Module "c:\Code\PsyLine\modules\StateStore.ps1" -Force
Import-Module "c:\Code\PsyLine\modules\MailIngest.ps1" -Force
Import-Module "c:\Code\PsyLine\modules\TeamsAndList.ps1" -Force

# Load Transcription Module
switch ($config.TranscriptionProvider) {
    "OpenAI" { Import-Module "c:\Code\PsyLine\modules\OpenAIWhisper.ps1" -Force }
    "Azure"  { Import-Module "c:\Code\PsyLine\modules\AzureSpeech.ps1" -Force }
    Default  { Import-Module "c:\Code\PsyLine\modules\AwsTranscribe.ps1" -Force }
}

# Load Extraction Module
switch ($config.ExtractionProvider) {
    "OpenAI" { Import-Module "c:\Code\PsyLine\modules\ExtractionOpenAI.ps1" -Force }
    "Azure"  { Import-Module "c:\Code\PsyLine\modules\ExtractionAzure.ps1" -Force }
    "AWS"    { Import-Module "c:\Code\PsyLine\modules\ExtractionAWS.ps1" -Force }
    Default  { Import-Module "c:\Code\PsyLine\modules\ExtractionCopilot.ps1" -Force }
}

# Authenticate (Placeholder - in PSU this might be via SecretManagement or Variables)
$graphToken = $Secret:GraphToken # PSU Secret
# AWS Auth is handled by environment variables or instance profile

# 1. Poll Mailbox
Write-Log -Message "Polling mailbox..." -Scope "Orchestration" -Feature "Main"
$messages = Get-VoicemailMessages -SharedMailboxUpn $config.SharedMailboxUpn -FolderId $config.MailboxFolder -AccessToken $graphToken

foreach ($msg in $messages) {
    $attachments = Get-MessageAttachments -SharedMailboxUpn $config.SharedMailboxUpn -MessageId $msg.id -AccessToken $graphToken
    
    foreach ($att in $attachments) {
        # Check extension
        $ext = [System.IO.Path]::GetExtension($att.name)
        if ($config.AllowedAttachmentExtensions -notcontains $ext) { continue }

        # Idempotency Check
        if (Test-IsProcessed -Path $config.StateStorePath -MessageId $msg.id -AttachmentId $att.id) {
            Write-Log -Message "Skipping processed attachment: $($att.name)" -Level Verbose -Scope "Orchestration" -Feature "Main"
            continue
        }

        Write-Log -Message "Processing attachment: $($att.name)" -Scope "Orchestration" -Feature "Main"

        try {
            # 2. Download Attachment
            $tempFile = [System.IO.Path]::GetTempFileName() + $ext
            Save-Attachment -Attachment $att -DestinationPath $tempFile
            Write-Log -Message "Downloaded attachment to $tempFile" -Level Debug -Scope "Orchestration" -Feature "Main"
            
            # 3. Transcribe (Modular)
            $jobId = "$($msg.id)-$($att.id)"
            $jobContext = Start-TranscriptionJob -FilePath $tempFile -Config $config -JobId $jobId
            
            # Poll for completion
            do {
                Start-Sleep -Seconds 5
                $status = Get-TranscriptionJobStatus -JobContext $jobContext
                Write-Log -Message "Transcription Status: $status" -Level Debug -Scope "Orchestration" -Feature "Main"
            } while ($status -in "IN_PROGRESS", "QUEUED")

            if ($status -ne "COMPLETED") {
                throw "Transcription failed."
            }

            # 4. Get Transcript & Extract Data
            $transcriptText = Receive-TranscriptionResult -JobContext $jobContext
            $extractedData = Invoke-Extraction -Transcript $transcriptText -Config $config -AccessToken $graphToken

            # 5. Write to List & Notify Teams
            $transcriptLink = ""
            if ($jobContext.Provider -eq "AWS") {
                 $transcriptLink = "https://s3.console.aws.amazon.com/s3/object/$($config.OutputBucket)?prefix=$($jobContext.OutputKey)"
            }

            $listItem = New-SharePointListItem -SiteId $config.SiteId -ListId $config.ListId -Fields @{
                Title = "Voicemail from $($msg.from.emailAddress.address)"
                PatientName = $extractedData.patientName
                PatientDOB = $extractedData.patientDOB
                CallbackNumber = $extractedData.callbackNumber
                RequestType = $extractedData.requestType
                Summary = $extractedData.summary
                Confidence = $extractedData.confidence
                NeedsReview = $extractedData.needsReview
                TranscriptLink = $transcriptLink
            } -AccessToken $graphToken
            
            Write-Log -Message "Created SharePoint Item: $($listItem.id)" -Level Information -Scope "Orchestration" -Feature "Main"

            Send-TeamsMessage -TeamId $config.TeamId -ChannelId $config.ChannelId `
                -Message "New Voicemail Processed. Patient: $($extractedData.patientName)" `
                -LinkUrl $listItem.webUrl -LinkText "View Item" -AccessToken $graphToken

            # 6. Mark as Processed
            Add-ProcessedItem -Path $config.StateStorePath -MessageId $msg.id -AttachmentId $att.id -Metadata @{
                JobId = $jobId
                Provider = $config.TranscriptionProvider
            }
            
            Write-Log -Message "Successfully processed $($att.name)" -Scope "Orchestration" -Feature "Main"
        }
        catch {
            Write-Log -Message "Error processing $($att.name): $_" -Level Error -Scope "Orchestration" -Feature "Main"
        }
        finally {
            if (Test-Path $tempFile) { Remove-Item $tempFile -Force }
        }
    }
}
