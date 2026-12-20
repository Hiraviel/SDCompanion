# ==============================================================================
# Module: core/Security.ps1
# Purpose: Input validation, path traversal protection, and safe process helpers
# ==============================================================================

$script:HostnameRegex = [regex]::new(
    '^(?=.{1,253}$)[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?)*$',
    [System.Text.RegularExpressions.RegexOptions]::Compiled
)

function Test-ValidNetworkTarget {
    param([string]$Target)

    if ([string]::IsNullOrWhiteSpace($Target)) { return $false }
    $trimmed = $Target.Trim()

    if ($trimmed -match '[\s;&|`$><''"\\/\*\?\[\]\{\}\(\)]') {
        return $false
    }

    $ipObj = $null
    if ([System.Net.IPAddress]::TryParse($trimmed, [ref]$ipObj)) {
        if ($ipObj.Equals([System.Net.IPAddress]::Any) -or $ipObj.Equals([System.Net.IPAddress]::IPv6Any)) {
            return $false
        }
        return $true
    }

    return $script:HostnameRegex.IsMatch($trimmed)
}

function Test-SafeChildPath {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][string]$TargetPath
    )
    try {
        $baseFull = [System.IO.Path]::GetFullPath($BaseDir).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
        $targetFull = [System.IO.Path]::GetFullPath($TargetPath)
        return $targetFull.StartsWith($baseFull, [System.StringComparison]::OrdinalIgnoreCase)
    } catch {
        return $false
    }
}

function Test-SafeHttpUrl {
    param([string]$Url)
    if ([string]::IsNullOrWhiteSpace($Url)) { return $false }
    $uri = $null
    if ([System.Uri]::TryCreate($Url.Trim(), [System.UriKind]::Absolute, [ref]$uri)) {
        return ($uri.Scheme -eq [System.Uri]::UriSchemeHttp -or $uri.Scheme -eq [System.Uri]::UriSchemeHttps)
    }
    return $false
}

function Open-SafeBrowserUrl {
    param([Parameter(Mandatory = $true)][string]$Url)
    if (-not (Test-SafeHttpUrl -Url $Url)) {
        Write-CompanionLog -Level "WARN" -Message "Blocked unsafe URL launch: $Url"
        return $false
    }
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $Url.Trim()
        $psi.UseShellExecute = $true
        [void][System.Diagnostics.Process]::Start($psi)
        return $true
    } catch {
        Write-CompanionLog -Level "ERROR" -Message "Failed opening URL '$Url': $($_.Exception.Message)"
        return $false
    }
}

function Open-SafeTextEditor {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][string]$FilePath,
        [string]$DefaultContent = ""
    )
    if (-not (Test-SafeChildPath -BaseDir $BaseDir -TargetPath $FilePath)) {
        Write-CompanionLog -Level "WARN" -Message "Blocked attempt to open path outside base directory: $FilePath"
        return $false
    }

    try {
        $parentDir = Split-Path -Parent $FilePath
        if ($parentDir -and -not (Test-Path $parentDir)) {
            New-Item -Path $parentDir -ItemType Directory -Force | Out-Null
        }
        if (-not (Test-Path $FilePath)) {
            [System.IO.File]::WriteAllText($FilePath, $DefaultContent, [System.Text.Encoding]::UTF8)
        }
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = (Join-Path $env:SystemRoot "System32\notepad.exe")
        if (-not (Test-Path $psi.FileName)) { $psi.FileName = "notepad.exe" }
        $psi.Arguments = '"' + $FilePath + '"'
        $psi.UseShellExecute = $true
        [void][System.Diagnostics.Process]::Start($psi)
        return $true
    } catch {
        Write-CompanionLog -Level "ERROR" -Message "Failed to launch editor for '$FilePath': $($_.Exception.Message)"
        return $false
    }
}
