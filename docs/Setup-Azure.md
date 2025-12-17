# Azure Speech Configuration

To use Azure AI Speech for transcription.

## Prerequisites

1. **Azure Subscription**: Create an Azure AI Speech resource in the Azure Portal.
2. **AWS S3 Access**: This module currently uses your existing AWS S3 bucket to host the file temporarily for Azure to fetch.
   - The script generates a **Pre-Signed URL** (valid for 24 hours) for the S3 object.
   - Azure Speech service downloads the file from this URL.

## Configuration

1. Get your **Key** and **Region** from the Azure Speech resource "Keys and Endpoint" blade.
2. Update `config/config.psd1`:
   - `TranscriptionProvider = "Azure"`
   - `AzureSpeechKey = "your-key"`
   - `AzureSpeechRegion = "eastus"` (or your region)

## Note on Data Flow

Audio files flow from:
`Mailbox -> Local Temp -> AWS S3 (Encrypted) -> Azure Speech (via Presigned URL) -> Transcript Text`
