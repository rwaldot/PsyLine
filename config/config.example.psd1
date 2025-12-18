@{
    # M365 Configuration
    SharedMailboxUpn          = "voicemail@example.com"
    MailboxFolder             = "Inbox" # or specific folder ID
    AllowedAttachmentExtensions = @(".wav", ".mp3")
    
    # Transcription Configuration
    TranscriptionProvider     = "AWS" # Options: "AWS", "OpenAI", "Azure"

    # Extraction Configuration
    ExtractionProvider        = "Copilot" # Options: "Copilot", "OpenAI", "Azure", "AWS"
    
    # OpenAI Configuration
    OpenAiApiKey              = "sk-..." # Required if TranscriptionProvider or ExtractionProvider is OpenAI
    OpenAiBaseUrl             = ""       # Optional: Override for on-prem/local (e.g. http://localhost:9000/v1)
    OpenAiModel               = "gpt-4-turbo-preview" # Required if ExtractionProvider is OpenAI

    # Azure Speech Configuration
    AzureSpeechKey            = "azure-speech-key"
    AzureSpeechRegion         = "eastus"

    # Azure OpenAI Configuration (for Extraction)
    AzureOpenAiEndpoint       = "https://my-resource.openai.azure.com/"
    AzureOpenAiKey            = "azure-openai-key"
    AzureOpenAiDeployment     = "gpt-4"

    # AWS Configuration
    AwsRegion                 = "us-east-1"
    InputBucket               = "psyline-input-bucket-locked"
    OutputBucket              = "psyline-output-bucket-locked" # Can be same as input
    KmsKeyArn                 = "arn:aws:kms:us-east-1:123456789012:key/example-key-id"
    VocabularyName            = "MedicationVocabulary"
    AwsBedrockModelId         = "anthropic.claude-3-sonnet-20240229-v1:0" # Required if ExtractionProvider is AWS
    
    # Teams & SharePoint Configuration
    TeamId                    = "example-team-guid"
    ChannelId                 = "example-channel-guid"
    SiteId                    = "example-site-guid"
    ListId                    = "example-list-guid"
    
    # Application Settings
    RetentionHours            = 24
    PollingMinutes            = 5
    StateStorePath            = "c:\Code\PsyLine\data\state.db"
    LocalTestMode             = $false
}
