@{
    # M365 Configuration
    SharedMailboxUpn          = "voicemail@example.com"
    MailboxFolder             = "Inbox" # or specific folder ID
    AllowedAttachmentExtensions = @(".wav", ".mp3")
    
    # Transcription Configuration
    TranscriptionProvider     = "AWS" # Options: "AWS", "OpenAI", "Azure"
    
    # OpenAI Configuration
    OpenAiApiKey              = "sk-..." # Required if TranscriptionProvider is OpenAI
    OpenAiBaseUrl             = ""       # Optional: Override for on-prem/local (e.g. http://localhost:9000/v1)

    # Azure Speech Configuration
    AzureSpeechKey            = "azure-speech-key"
    AzureSpeechRegion         = "eastus"

    # AWS Configuration
    AwsRegion                 = "us-east-1"
    InputBucket               = "psyline-input-bucket-locked"
    OutputBucket              = "psyline-output-bucket-locked" # Can be same as input
    KmsKeyArn                 = "arn:aws:kms:us-east-1:123456789012:key/example-key-id"
    VocabularyName            = "MedicationVocabulary"
    
    # Teams & SharePoint Configuration
    TeamId                    = "example-team-guid"
    ChannelId                 = "example-channel-guid"
    SiteId                    = "example-site-guid"
    ListId                    = "example-list-guid"
    
    # Application Settings
    RetentionHours            = 24
    PollingMinutes            = 5
    StateStorePath            = "c:\Code\PsyLine\data\state.json"
    LocalTestMode             = $false
}
