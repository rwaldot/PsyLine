# SharePoint Setup

The automation script writes processed voicemail data to a SharePoint Online List.

## Required List Columns

Create a new Custom List in your SharePoint Site and add the following columns. Ensure the internal names match (usually by creating them without spaces first, then renaming the display name if desired, or just using the names below).

| Display Name | Type | Description |
| :--- | :--- | :--- |
| **Title** | Single line of text | Default column. Used for "Voicemail from [Email]" |
| **PatientName** | Single line of text | Extracted patient name |
| **PatientDOB** | Single line of text | Extracted date of birth (YYYY-MM-DD) |
| **CallbackNumber** | Single line of text | Extracted phone number |
| **RequestType** | Single line of text | e.g., Prescription Refill, Appointment, etc. |
| **Summary** | Multiple lines of text | Brief summary of the voicemail |
| **Confidence** | Number | Confidence score of the extraction (0-1 or percentage) |
| **NeedsReview** | Yes/No (Boolean) | Flag if manual review is required |
| **TranscriptLink** | Hyperlink | Link to the transcript file (S3 or other) |

## Permissions

The Microsoft Graph App or User account used by the script requires:

- `Sites.ReadWrite.All` (or specific site permissions)
- Write access to the specific List.

## Configuration

Update `config/config.psd1` with:

- `SiteId`: The GUID of the SharePoint Site.
- `ListId`: The GUID of the SharePoint List.
