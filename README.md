# PsyLine Automation Project

This PowerShell Universal (PSU) project automates the processing of voicemails from an M365 shared mailbox.

## Features

- **Ingestion**: Polls M365 mailbox for WAV attachments.
- **Modular Transcription**: Supports multiple transcription providers:
  - **AWS Transcribe**: Uses Amazon Transcribe with custom vocabulary.
  - **OpenAI Whisper**: Supports public API or on-prem/local deployments.
  - **Azure AI Speech**: Uses Azure Batch Transcription.
- **Modular Extraction**: Supports multiple LLM providers for data extraction:
  - **Microsoft Copilot**: Uses Graph API.
  - **OpenAI**: Uses GPT-4 via API.
  - **Azure OpenAI**: Uses Azure-hosted models.
  - **AWS Bedrock**: Uses Claude 3 or other models.
- **Notification**: Updates a SharePoint List and posts to a Teams Channel.
- **Security**: Uses S3 SSE-KMS, strict IAM, and secure token storage.
- **Idempotency**: Tracks processed messages to prevent duplicates.

## Prerequisites

1. **PowerShell Universal**: Installed and running.
2. **Modules**:
   - `AWSPowerShell` (if using AWS)
   - `PSSQLite` (for state management)
3. **Microsoft Graph App**: Registered with delegated permissions (Mail.Read.Shared, Chat.ReadWrite, Sites.ReadWrite.All, etc.).
4. **Transcription Provider**: An account/resource for your chosen provider (AWS, OpenAI, or Azure).

## Setup Guides

Please refer to the specific setup guides for your components:

- **[SharePoint Setup](docs/Setup-SharePoint.md)**: Required List columns and permissions.
- **[AWS Configuration](docs/Setup-AWS.md)**: S3, KMS, and Transcribe setup.
- **[OpenAI Configuration](docs/Setup-OpenAI.md)**: API Key and On-Prem URL setup.
- **[Azure Configuration](docs/Setup-Azure.md)**: Speech Resource setup.
- **[Extraction Configuration](docs/Setup-Extraction.md)**: Setup for Copilot, OpenAI, Azure, and AWS extraction.

## Quick Start

1. **Configuration**:
   - Copy `config/config.example.psd1` to `config/config.psd1`.
   - Edit `config/config.psd1` with your environment details.
   - Select your `TranscriptionProvider`.

2. **Secrets**:
   - Create a Secret in PSU named `GraphToken` containing a valid OAuth access token.

3. **State Store**:
   - Ensure `data/` directory exists and is writable.

## Running

### Scheduled Job

Create a Schedule in PSU to run `scripts/Main.ps1` every `PollingMinutes` (e.g., 5 mins).

### Local Test

Run `scripts/LocalTest.ps1` to process a single local WAV file (`data/test.wav`) to verify integration without checking email.

## Modules

- `MailIngest.ps1`: Graph API wrapper for Mail.
- `AwsTranscribe.ps1`: AWS Transcribe implementation.
- `OpenAIWhisper.ps1`: OpenAI Whisper implementation.
- `AzureSpeech.ps1`: Azure Speech implementation.
- `CopilotExtract.ps1`: Logic for prompting Copilot and parsing JSON.
- `TeamsAndList.ps1`: Graph API wrapper for SharePoint/Teams.
- `StateStore.ps1`: JSON-based state management.

## Security Notes

- **General**:
  - Rotate Graph tokens or implement a refresh flow in PSU.
  - Monitor `data/state.json` size; implement cleanup if needed.
  - Ensure `config.psd1` is excluded from source control if it contains secrets (use `config.example.psd1` for repo).

- **Module Specific**:
  - Refer to the individual setup guides in `docs/` for security considerations specific to AWS, OpenAI, and Azure.
