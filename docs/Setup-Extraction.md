# Extraction Setup Guide

PsyLine supports multiple providers for extracting structured data from voicemail transcripts. This guide explains how to configure each provider.

## Configuration

The extraction provider is configured in `config/config.psd1` using the `ExtractionProvider` setting.

```powershell
ExtractionProvider = "Copilot" # Options: "Copilot", "OpenAI", "Azure", "AWS"
```

## Providers

### 1. Microsoft Copilot (Graph API)

Uses the Microsoft Graph API `/chat/completions` endpoint. This is the default provider.

**Requirements:**

- An Azure AD App Registration with `Chat.ReadWrite` permissions (or appropriate scope for Copilot).
- A valid Graph Access Token (handled by the application authentication).

**Configuration:**
No specific configuration in `config.psd1` other than `ExtractionProvider = "Copilot"`.

### 2. OpenAI

Uses the OpenAI API (e.g., GPT-4).

**Requirements:**

- An OpenAI API Key.

**Configuration:**

```powershell
ExtractionProvider = "OpenAI"
OpenAiApiKey       = "sk-..."
OpenAiModel        = "gpt-4-turbo-preview"
# Optional: OpenAiBaseUrl = "http://..."
```

### 3. Azure OpenAI

Uses Azure OpenAI Service.

**Requirements:**

- An Azure OpenAI resource and a deployed model (e.g., GPT-4).

**Configuration:**

```powershell
ExtractionProvider    = "Azure"
AzureOpenAiEndpoint   = "https://your-resource.openai.azure.com/"
AzureOpenAiKey        = "your-api-key"
AzureOpenAiDeployment = "deployment-name"
```

### 4. AWS Bedrock

Uses AWS Bedrock models (e.g., Claude 3).

**Requirements:**

- AWS Credentials configured in the environment (or via Instance Profile).
- Access enabled for the specified model in AWS Bedrock.
- `AWSPowerShell` module installed.

**Configuration:**

```powershell
ExtractionProvider = "AWS"
AwsRegion          = "us-east-1"
AwsBedrockModelId  = "anthropic.claude-3-sonnet-20240229-v1:0"
```

## Output Structure

All providers return a standardized JSON object:

```json
{
  "patientName": "John Doe",
  "patientDOB": "1980-01-01",
  "callbackNumber": "555-123-4567",
  "requestType": "Refill",
  "medications": ["Lisinopril"],
  "summary": "Requesting refill for Lisinopril.",
  "confidence": 0.95,
  "needsReview": false
}
```
