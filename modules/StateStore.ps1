# Requires -Modules PSSQLite

function Initialize-StateStore {
    param (
        [string]$Path
    )
    
    # Check for PSSQLite module
    if (-not (Get-Module -ListAvailable PSSQLite)) {
        Write-Log -Message "PSSQLite module is required but not found. Please run 'Install-Module PSSQLite'." -Level Error -Scope "State" -Feature "SQLite"
        throw "PSSQLite module not found."
    }
    Import-Module PSSQLite -ErrorAction SilentlyContinue

    $dir = [System.IO.Path]::GetDirectoryName($Path)
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    $query = @"
    CREATE TABLE IF NOT EXISTS ProcessedItems (
        MessageId TEXT NOT NULL,
        AttachmentId TEXT NOT NULL,
        Timestamp TEXT NOT NULL,
        Metadata TEXT,
        PRIMARY KEY (MessageId, AttachmentId)
    );
"@
    try {
        Invoke-SqliteQuery -DataSource $Path -Query $query -ErrorAction Stop
    }
    catch {
        Write-Log -Message "Failed to initialize SQLite DB: $_" -Level Error -Scope "State" -Feature "SQLite"
        throw
    }
}

function Test-IsProcessed {
    param (
        [string]$Path,
        [string]$MessageId,
        [string]$AttachmentId
    )

    Initialize-StateStore -Path $Path

    $query = "SELECT 1 FROM ProcessedItems WHERE MessageId = @MessageId AND AttachmentId = @AttachmentId LIMIT 1"
    $params = @{
        MessageId = $MessageId
        AttachmentId = $AttachmentId
    }

    try {
        $result = Invoke-SqliteQuery -DataSource $Path -Query $query -SqlParameters $params -ErrorAction Stop
        return $null -ne $result
    }
    catch {
        Write-Log -Message "Failed to query state store: $_" -Level Error -Scope "State" -Feature "SQLite"
        return $false
    }
}

function Add-ProcessedItem {
    param (
        [string]$Path,
        [string]$MessageId,
        [string]$AttachmentId,
        [hashtable]$Metadata
    )

    Initialize-StateStore -Path $Path

    $jsonMetadata = $Metadata | ConvertTo-Json -Depth 5 -Compress
    $timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssZ")

    $query = "INSERT INTO ProcessedItems (MessageId, AttachmentId, Timestamp, Metadata) VALUES (@MessageId, @AttachmentId, @Timestamp, @Metadata)"
    $params = @{
        MessageId = $MessageId
        AttachmentId = $AttachmentId
        Timestamp = $timestamp
        Metadata = $jsonMetadata
    }

    try {
        Invoke-SqliteQuery -DataSource $Path -Query $query -SqlParameters $params -ErrorAction Stop
    }
    catch {
        Write-Log -Message "Failed to write to state store: $_" -Level Error -Scope "State" -Feature "SQLite"
        throw
    }
}
