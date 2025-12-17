function Get-StateStore {
    param (
        [string]$Path
    )

    if (-not (Test-Path $Path)) {
        return @{}
    }

    try {
        $json = Get-Content -Path $Path -Raw -ErrorAction Stop
        return $json | ConvertFrom-Json -AsHashtable
    }
    catch {
        Write-Log -Message "Failed to read state store: $_" -Level Warning -Scope "State" -Feature "FileIO"
        return @{}
    }
}

function Set-StateStore {
    param (
        [string]$Path,
        [hashtable]$State
    )

    try {
        $json = $State | ConvertTo-Json -Depth 10
        $json | Set-Content -Path $Path -Force -ErrorAction Stop
    }
    catch {
        Write-Log -Message "Failed to write state store: $_" -Level Error -Scope "State" -Feature "FileIO"
        throw
    }
}

function Test-IsProcessed {
    param (
        [string]$Path,
        [string]$MessageId,
        [string]$AttachmentId
    )

    $state = Get-StateStore -Path $Path
    $key = "$MessageId-$AttachmentId"
    return $state.ContainsKey($key)
}

function Add-ProcessedItem {
    param (
        [string]$Path,
        [string]$MessageId,
        [string]$AttachmentId,
        [hashtable]$Metadata
    )

    $state = Get-StateStore -Path $Path
    $key = "$MessageId-$AttachmentId"
    
    $state[$key] = @{
        Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssZ")
        Metadata  = $Metadata
    }

    Set-StateStore -Path $Path -State $state
}
