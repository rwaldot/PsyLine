# Local Test Mode Script
param(
    [string]$ConfigPath = "c:\Code\PsyLine\config\config.psd1",
    [string]$TestWavPath = "c:\Code\PsyLine\data\test.wav"
)

# Load Config
$config = Import-PowerShellDataFile -Path $ConfigPath

# Load Modules
switch ($config.TranscriptionProvider) {
    "OpenAI" { Import-Module "c:\Code\PsyLine\modules\OpenAIWhisper.ps1" -Force }
    "Azure"  { Import-Module "c:\Code\PsyLine\modules\AzureSpeech.ps1" -Force }
    Default  { Import-Module "c:\Code\PsyLine\modules\AwsTranscribe.ps1" -Force }
}
Import-Module "c:\Code\PsyLine\modules\CopilotExtract.ps1" -Force

# Mock Token for Test
$graphToken = $Secret:GraphToken 

if (-not (Test-Path $TestWavPath)) {
    Write-Error "Test WAV file not found at $TestWavPath"
    exit
}

Write-Output "Starting Local Test..."

try {
    # 1. Transcribe (Modular)
    Write-Output "Starting Transcription using $($config.TranscriptionProvider)..."
    $jobId = "test-job-$(Get-Date -Format 'yyyyMMddHHmmss')"
    
    $jobContext = Start-TranscriptionJob -FilePath $TestWavPath -Config $config -JobId $jobId
    
    # Poll
    do {
        Write-Output "Waiting for transcription..."
        Start-Sleep -Seconds 5
        $status = Get-TranscriptionJobStatus -JobContext $jobContext
    } while ($status -in "IN_PROGRESS", "QUEUED")

    if ($status -ne "COMPLETED") {
        throw "Transcription failed."
    }
    Write-Output "Transcription Completed."

    # 2. Extract
    Write-Output "Fetching Transcript..."
    $transcriptText = Receive-TranscriptionResult -JobContext $jobContext
    Write-Output "Transcript: $transcriptText"

    Write-Output "Calling Copilot Extraction..."
    $extractedData = Invoke-CopilotChat -Transcript $transcriptText -AccessToken $graphToken
    
    Write-Output "Extracted Data:"
    $extractedData | Format-List

    Write-Output "Test Complete."
}
catch {
    Write-Error "Test Failed: $_"
}
