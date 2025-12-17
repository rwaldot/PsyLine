function New-SharePointListItem {
    param (
        [string]$SiteId,
        [string]$ListId,
        [hashtable]$Fields,
        [string]$AccessToken
    )

    $uri = "https://graph.microsoft.com/v1.0/sites/$SiteId/lists/$ListId/items"
    
    $body = @{
        fields = $Fields
    }

    $headers = @{
        "Authorization" = "Bearer $AccessToken"
        "Content-Type"  = "application/json"
    }

    return Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body ($body | ConvertTo-Json)
}

function Send-TeamsMessage {
    param (
        [string]$TeamId,
        [string]$ChannelId,
        [string]$Message,
        [string]$LinkUrl,
        [string]$LinkText,
        [string]$AccessToken
    )

    $uri = "https://graph.microsoft.com/v1.0/teams/$TeamId/channels/$ChannelId/messages"
    
    $body = @{
        body = @{
            contentType = "html"
            content = "$Message <br><a href='$LinkUrl'>$LinkText</a>"
        }
    }

    $headers = @{
        "Authorization" = "Bearer $AccessToken"
        "Content-Type"  = "application/json"
    }

    return Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body ($body | ConvertTo-Json)
}
