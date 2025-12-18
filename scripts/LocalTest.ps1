# Local Test Mode Script
param(
    [string]$ConfigPath = "c:\Code\PsyLine\config\config.psd1",
    [string]$TestWavPath = "c:\Code\PsyLine\data\test.wav"
)

# Load Config
$config = Import-PowerShellDataFile -Path $ConfigPath

# Load Modules
Import-Module "c:\Code\PsyLine\modules\Logging.ps1" -Force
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

# Mock Token for Test
$graphToken = $Secret:GraphToken 

if (-not (Test-Path $TestWavPath)) {
    Write-Log -Message "Test WAV file not found at $TestWavPath" -Level Error -Scope "Test" -Feature "LocalTest"
    exit
}

Write-Log -Message "Starting Local Test..." -Scope "Test" -Feature "LocalTest"

try {
    # 1. Transcribe (Modular)
    Write-Log -Message "Starting Transcription using $($config.TranscriptionProvider)..." -Scope "Test" -Feature "LocalTest"
    $jobId = "test-job-$(Get-Date -Format 'yyyyMMddHHmmss')"
    
    $jobContext = Start-TranscriptionJob -FilePath $TestWavPath -Config $config -JobId $jobId
    
    # Poll
    do {
        Write-Log -Message "Waiting for transcription..." -Level Debug -Scope "Test" -Feature "LocalTest"
        Start-Sleep -Seconds 5
        $status = Get-TranscriptionJobStatus -JobContext $jobContext
    } while ($status -in "IN_PROGRESS", "QUEUED")

    if ($status -ne "COMPLETED") {
        throw "Transcription failed."
    }
    Write-Log -Message "Transcription Completed." -Scope "Test" -Feature "LocalTest"

    # 2. Extract
    Write-Log -Message "Fetching Transcript..." -Level Debug -Scope "Test" -Feature "LocalTest"
    $transcriptText = Receive-TranscriptionResult -JobContext $jobContext
    Write-Log -Message "Transcript: $transcriptText" -Level Debug -Scope "Test" -Feature "LocalTest"

    Write-Log -Message "Calling Extraction ($($config.ExtractionProvider))..." -Scope "Test" -Feature "LocalTest"
    $extractedData = Invoke-Extraction -Transcript $transcriptText -Config $config -AccessToken $graphToken
    
    Write-Log -Message "Extracted Data:" -Scope "Test" -Feature "LocalTest"
    $extractedData | Format-List

    Write-Log -Message "Test Complete." -Scope "Test" -Feature "LocalTest"
}
catch {
    Write-Log -Message "Test Failed: $_" -Level Error -Scope "Test" -Feature "LocalTest"
}
