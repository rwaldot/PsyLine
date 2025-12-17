# OpenAI Whisper Configuration

To use OpenAI's Whisper model for transcription.

## Option A: Public API

1. Obtain an API Key from [platform.openai.com](https://platform.openai.com).
2. Update `config/config.psd1`:
   - `TranscriptionProvider = "OpenAI"`
   - `OpenAiApiKey = "sk-..."`

## Option B: On-Prem / Local Hosting

If you are hosting a Whisper-compatible API locally (e.g., using a local LLM runner or container):

1. Ensure the API is compatible with the OpenAI `/v1/audio/transcriptions` endpoint.
2. Update `config/config.psd1`:
   - `TranscriptionProvider = "OpenAI"`
   - `OpenAiBaseUrl = "http://your-server:port/v1"`
   - `OpenAiApiKey` (Optional, depending on your local server auth).
