# AWS Configuration

If using **AWS Transcribe** as your transcription provider, or using **Azure Speech** (which currently leverages S3 for intermediate storage), follow these steps.

## 1. S3 Buckets

Create two S3 buckets (or use one for both):

- **Input Bucket**: Stores the raw audio files downloaded from email.
- **Output Bucket**: Stores the JSON transcript results (for AWS Transcribe).

Update `config/config.psd1`:

- `InputBucket`
- `OutputBucket`
- `AwsRegion`

### Security Note

- **Block Public Access**: Ensure both S3 buckets have "Block all public access" enabled.
- **Encryption**: Use SSE-KMS (Server-Side Encryption with KMS) to protect data at rest.
- **Lifecycle Policies**: Configure lifecycle rules to automatically delete old audio files and transcripts after a retention period (e.g., 30 days) to minimize data exposure.

## 2. KMS Key (Encryption)

Create a Customer Managed KMS Key to encrypt the audio files at rest.

- Ensure the IAM Role/User running the script has `kms:GenerateDataKey` and `kms:Decrypt` permissions.
- Ensure the AWS Transcribe Service Principal (`transcribe.amazonaws.com`) has permission to `kms:Decrypt` this key (if using AWS Transcribe).

Update `config/config.psd1`:

- `KmsKeyArn`

## 3. IAM Permissions

The credentials used by the script (Environment Variables, Instance Profile, or AWS CLI profile) need the following permissions:

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "s3:PutObject",
                "s3:GetObject",
                "s3:ListBucket"
            ],
            "Resource": [
                "arn:aws:s3:::your-input-bucket",
                "arn:aws:s3:::your-input-bucket/*",
                "arn:aws:s3:::your-output-bucket",
                "arn:aws:s3:::your-output-bucket/*"
            ]
        },
        {
            "Effect": "Allow",
            "Action": [
                "transcribe:StartTranscriptionJob",
                "transcribe:GetTranscriptionJob"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "kms:Decrypt",
                "kms:GenerateDataKey"
            ],
            "Resource": "arn:aws:kms:region:account:key/your-key-id"
        }
    ]
}
```

## 4. Custom Vocabulary (Optional)

If using AWS Transcribe, you can create a custom vocabulary for medical terms.

- Create the vocabulary in the AWS Console.
- Update `VocabularyName` in `config/config.psd1`.
