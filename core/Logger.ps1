# ==============================================================================
# Module: core/Logger.ps1
# Purpose: Lightweight local diagnostic logging with automatic size rotation
# ==============================================================================

function Initialize-CompanionLogger {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [int]$MaxLogBytes = 524288
    )
    $logDir = Join-Path $BaseDir "logs"
    if (-not (Test-Path $logDir)) {
        New-Item -Path $logDir -ItemType Directory -Force | Out-Null
    }
    $script:LogFilePath = Join-Path $logDir "companion.log"
    $script:MaxLogBytes = $MaxLogBytes
}

function Write-CompanionLog {
    param(
        [Parameter(Mandatory = $true)][ValidateSet("INFO", "WARN", "ERROR")][string]$Level,
        [Parameter(Mandatory = $true)][string]$Message
    )
    if ([string]::IsNullOrWhiteSpace($script:LogFilePath)) { return }
    try {
        if (Test-Path $script:LogFilePath) {
            $len = (Get-Item $script:LogFilePath -ErrorAction SilentlyContinue).Length
            if ($len -ge $script:MaxLogBytes) {
                $backup = "$($script:LogFilePath).old"
                if (Test-Path $backup) { Remove-Item $backup -Force -ErrorAction SilentlyContinue }
                Move-Item -Path $script:LogFilePath -Destination $backup -Force -ErrorAction SilentlyContinue
            }
        }
        $ts = [System.DateTime]::Now.ToString("yyyy-MM-dd HH:mm:ss.fff")
        $line = "[$ts] [$Level] $Message`r`n"
        [System.IO.File]::AppendAllText($script:LogFilePath, $line, [System.Text.Encoding]::UTF8)
    } catch {
        # Last-resort guard: logging must never crash the UI thread
    }
}
