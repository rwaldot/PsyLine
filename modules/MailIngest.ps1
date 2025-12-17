function Invoke-GraphRequest {
    param (
        [string]$Uri,
        [string]$Method = "GET",
        [hashtable]$Body,
        [string]$AccessToken
    )

    $headers = @{
        "Authorization" = "Bearer $AccessToken"
        "Content-Type"  = "application/json"
    }

    $params = @{
        Uri         = $Uri
        Method      = $Method
        Headers     = $headers
        ErrorAction = "Stop"
    }

    if ($Body) {
        $params.Body = $Body | ConvertTo-Json -Depth 10
    }

    $retries = 0
    $maxRetries = 3

    while ($retries -lt $maxRetries) {
        try {
            Write-Log -Message "Invoking Graph API: $Method $Uri" -Level Debug -Scope "Ingestion" -Feature "Graph"
            return Invoke-RestMethod @params
        }
        catch {
            $statusCode = $_.Exception.Response.StatusCode.value__
            if ($statusCode -eq 429 -or $statusCode -eq 503) {
                $retries++
                $backoff = $retries * 2
                Write-Log -Message "Graph API request failed ($statusCode). Retrying in $backoff seconds..." -Level Warning -Scope "Ingestion" -Feature "Graph"
                Start-Sleep -Seconds $backoff
            }
            else {
                Write-Log -Message "Graph API request failed: $_" -Level Error -Scope "Ingestion" -Feature "Graph"
                throw
            }
        }
    }
    throw "Max retries exceeded for Graph API request."
}

function Get-VoicemailMessages {
    param (
        [string]$SharedMailboxUpn,
        [string]$FolderId = "Inbox",
        [string]$AccessToken
    )

    $uri = "https://graph.microsoft.com/v1.0/users/$SharedMailboxUpn/mailFolders/$FolderId/messages?`$filter=hasAttachments eq true&`$select=id,subject,receivedDateTime,from,hasAttachments"
    
    return Invoke-GraphRequest -Uri $uri -AccessToken $AccessToken
}

function Get-MessageAttachments {
    param (
        [string]$SharedMailboxUpn,
        [string]$MessageId,
        [string]$AccessToken
    )

    $uri = "https://graph.microsoft.com/v1.0/users/$SharedMailboxUpn/messages/$MessageId/attachments"
    return Invoke-GraphRequest -Uri $uri -AccessToken $AccessToken
}

function Save-Attachment {
    param (
        [PSCustomObject]$Attachment,
        [string]$DestinationPath
    )

    $bytes = [Convert]::FromBase64String($Attachment.contentBytes)
    [System.IO.File]::WriteAllBytes($DestinationPath, $bytes)
    return $DestinationPath
}
