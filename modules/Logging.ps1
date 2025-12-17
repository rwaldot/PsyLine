function Write-Log {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Message,
        
        [Parameter()]
        [ValidateSet("Information", "Warning", "Error", "Verbose", "Debug")]
        [string]$Level = "Information",

        [Parameter()]
        [string]$Scope,

        [Parameter()]
        [string]$Feature,

        [Parameter()]
        [string]$Resource
    )

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $context = @()
    if ($Scope) { $context += "Scope=$Scope" }
    if ($Feature) { $context += "Feature=$Feature" }
    if ($Resource) { $context += "Resource=$Resource" }
    $contextStr = if ($context) { " [$($context -join ', ')]" } else { "" }

    $formattedMessage = "[$timestamp] [$Level]$contextStr $Message"

    # Check if running in PSU (Write-PSULog is available)
    if (Get-Command Write-PSULog -ErrorAction SilentlyContinue) {
        # Pass standard parameters. Scope/Feature/Resource are passed if supported by the version of PSU, 
        # otherwise we rely on the message content or extend this based on specific PSU version capabilities.
        # Assuming standard Write-PSULog might not have these exact parameters, we'll include them in the message 
        # for visibility in the PSU log viewer if they aren't native columns.
        
        # However, if the user specifically requested these structures, we attempt to pass them if possible,
        # or map them to available parameters. For now, we'll prepend to message to ensure visibility.
        
        Write-PSULog -Message "$contextStr $Message" -Level $Level
    }
    else {
        # Fallback for local testing
        switch ($Level) {
            "Information" { Write-Host $formattedMessage -ForegroundColor Cyan }
            "Warning"     { Write-Warning $formattedMessage }
            "Error"       { Write-Error $formattedMessage }
            "Verbose"     { Write-Verbose $formattedMessage }
            "Debug"       { Write-Debug $formattedMessage }
        }
    }
}
