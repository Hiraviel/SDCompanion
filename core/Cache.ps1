# ==============================================================================
# Module: core/Cache.ps1
# Purpose: High-performance data caching with LastWriteTime change detection
# ==============================================================================

$global:templateFile  = Join-Path $scriptDir "templates.txt"
if (-not (Test-Path $global:templateFile)) {
    $global:templateFile = Join-Path $scriptDir "templates.md"
}
$global:transfersFile = Join-Path $scriptDir "transfers.txt"
$global:kbsFile       = Join-Path $scriptDir "kbs.txt"
$global:drivesFile    = Join-Path $scriptDir "drives.txt"

$global:Templates      = @{}
$global:OutageTemplate = $null
$global:TransfersList  = [System.Collections.Generic.List[PSObject]]::new()
$global:KbsList        = [System.Collections.Generic.List[PSObject]]::new()
$global:DrivesList     = [System.Collections.Generic.List[PSObject]]::new()

$global:TemplateLastWriteUtc  = [datetime]::MinValue
$global:TransfersLastWriteUtc = [datetime]::MinValue
$global:KbsLastWriteUtc       = [datetime]::MinValue
$global:DrivesLastWriteUtc    = [datetime]::MinValue

$global:TemplateRegex = [regex]::new('(?m)^.*?\[(0?[1-8]|OUTAGE)\]\s*([^\r\n]*)\r?\n([\s\S]*?)(?=^.*?\[(?:0?[1-8]|OUTAGE)\]|\Z)', [System.Text.RegularExpressions.RegexOptions]::Compiled)

function Load-TemplatesData([bool]$force = $false) {
    if (-not (Test-Path $global:templateFile)) {
        if (Test-Path (Join-Path $scriptDir "templates.md")) {
            $global:templateFile = Join-Path $scriptDir "templates.md"
        }
    }

    if (Test-Path $global:templateFile) {
        try {
            $lastWrite = (Get-Item $global:templateFile).LastWriteTimeUtc
            if (-not $force -and $lastWrite -eq $global:TemplateLastWriteUtc -and $global:Templates.Count -gt 0) {
                return $false # Data unchanged, served from cache
            }

            $rawText = [System.IO.File]::ReadAllText($global:templateFile, [System.Text.Encoding]::UTF8)
            $matches = $global:TemplateRegex.Matches($rawText)

            $newTemplates = @{}
            $newOutage = $null

            foreach ($m in $matches) {
                $tag = $m.Groups[1].Value.ToUpper().Trim()
                $rawHeader = $m.Groups[2].Value.Trim()
                $cleanHeader = $rawHeader -replace '^[\*\s#\\-]+|[\*\s#\\-]+$', ''
                $body = $m.Groups[3].Value

                $clean = $body -replace '&#x09;', "`t"
                $clean = $clean -replace '\\([*\[\]_#&])', '$1'
                $lines = ($clean -split "\r?\n") | ForEach-Object { $_.Trim() } | Where-Object { $_.Length -gt 0 }

                $itemData = @{
                    Header = $cleanHeader
                    Body   = ($lines -join "`r`n")
                    Lines  = $lines
                }

                if ($tag -eq "OUTAGE") {
                    $newOutage = $itemData
                } else {
                    $num = [int]$tag
                    $newTemplates[$num] = $itemData
                }
            }

            $global:Templates = $newTemplates
            $global:OutageTemplate = $newOutage
            $global:TemplateLastWriteUtc = $lastWrite
            return $true
        } catch { return $false }
    }
    return $false
}

function Load-TransfersData([bool]$force = $false) {
    if (-not (Test-Path $global:transfersFile)) {
        $defaultTransfers = @"
Kronos, Payroll
Path lite, Clinical Apps
Salesforce, Soporte Salesforce (866-799-7424)
Workday / TMSS, TMSC People Services (866-432-8482)
Benefits / Insurance, Benefits Team
Concur Expenses, AP_SPOC (AP Concur Helpdesk)
Physician Line, Medical Staff Support (844-382-7497)
Change Healthcare, Vendor Support (1-800-457-1209)
PRISM / FedEx, Supply Chain (866-432-8482)
"@
        [System.IO.File]::WriteAllText($global:transfersFile, $defaultTransfers, [System.Text.Encoding]::UTF8)
    }

    if (Test-Path $global:transfersFile) {
        try {
            $lastWrite = (Get-Item $global:transfersFile).LastWriteTimeUtc
            if (-not $force -and $lastWrite -eq $global:TransfersLastWriteUtc -and $global:TransfersList.Count -gt 0) {
                return $false
            }

            $newList = [System.Collections.Generic.List[PSObject]]::new()
            $tLines = [System.IO.File]::ReadAllLines($global:transfersFile, [System.Text.Encoding]::UTF8)
            foreach ($line in $tLines) {
                $trimmed = $line.Trim()
                if ($trimmed -and -not $trimmed.StartsWith("#")) {
                    $parts = if ($trimmed.Contains(",")) { $trimmed.Split(",", 2) } else { $trimmed.Split("|", 2) }
                    if ($parts.Count -ge 2) {
                        $obj = [PSCustomObject]@{
                            Item   = $parts[0].Trim()
                            Target = $parts[1].Trim()
                        }
                        $newList.Add($obj)
                    }
                }
            }
            $global:TransfersList = $newList
            $global:TransfersLastWriteUtc = $lastWrite
            return $true
        } catch { return $false }
    }
    return $false
}

function Load-KbsData([bool]$force = $false) {
    if (-not (Test-Path $global:kbsFile)) {
        $defaultKBs = @"
KB0012488, Active Directory - Account Unlock & Password Reset (DRA/SSO)
KB0042688, Password Change - Domestic Teammates on Windows PCs
KB0043806, Investigating Account Lockouts via LogRhythm
KB0039030, Multi-Factor Authentication (MFA) Troubleshooting
KB0044548, Active Directory - New Teammates setup credentials error
KB0019925, Network Outage Diagnostics - Rivermine Ping (WAN/LAN/GW)
KB0012694, Phone System & Telephony Outage Template
KB0013713, Clinic IP Subnet Scheme & Device Addressing
KB0015053, Service Desk Reassignment List & Out of Scope Transfers
KB0015591, Physician Support Line Routing
KB0029537, HP - Managed Print Services (MPS) Field Only
KB0044836, Workspace ONE to Intune Mobile Device Migration
PRB0024605, Windows 11 BSOD after update (24H2 / cumulative)
KB0023514, Adjusting Your PC's Date and Time
KB0044860, Teammate Central - Role Based Home Screen View
KB0016306, Contacting Clinical Education and Training (ClinEd)
KB0013237, ServiceNow - Coaching Loop Assessment Process
"@
        [System.IO.File]::WriteAllText($global:kbsFile, $defaultKBs, [System.Text.Encoding]::UTF8)
    }

    if (Test-Path $global:kbsFile) {
        try {
            $lastWrite = (Get-Item $global:kbsFile).LastWriteTimeUtc
            if (-not $force -and $lastWrite -eq $global:KbsLastWriteUtc -and $global:KbsList.Count -gt 0) {
                return $false
            }

            $newList = [System.Collections.Generic.List[PSObject]]::new()
            $kLines = [System.IO.File]::ReadAllLines($global:kbsFile, [System.Text.Encoding]::UTF8)
            foreach ($line in $kLines) {
                $trimmed = $line.Trim()
                if ($trimmed -and -not $trimmed.StartsWith("#")) {
                    $parts = if ($trimmed.Contains(",")) { $trimmed.Split(",", 2) } else { $trimmed.Split("|", 2) }
                    if ($parts.Count -ge 2) {
                        $obj = [PSCustomObject]@{
                            KbNumber = $parts[0].Trim()
                            Desc     = $parts[1].Trim()
                        }
                        $newList.Add($obj)
                    }
                }
            }
            $global:KbsList = $newList
            $global:KbsLastWriteUtc = $lastWrite
            return $true
        } catch { return $false }
    }
    return $false
}

function Load-DrivesData([bool]$force = $false) {
    if (-not (Test-Path $global:drivesFile)) {
        $defaultDrives = @"
G:, \\ftlswfile01\shared
H:, \\den2-fs03\homedirectories\%username%
I:, \\itscorp4\groups
J:, \\files\cbo\phl\jdrive
K:, \\files\cbo\sea\kdrive
L:, \\files\cbo\sea\ldrive
M:, \\ghps1\legal99
"@
        [System.IO.File]::WriteAllText($global:drivesFile, $defaultDrives, [System.Text.Encoding]::UTF8)
    }

    if (Test-Path $global:drivesFile) {
        try {
            $lastWrite = (Get-Item $global:drivesFile).LastWriteTimeUtc
            if (-not $force -and $lastWrite -eq $global:DrivesLastWriteUtc -and $global:DrivesList.Count -gt 0) {
                return $false
            }

            $newList = [System.Collections.Generic.List[PSObject]]::new()
            $dLines = [System.IO.File]::ReadAllLines($global:drivesFile, [System.Text.Encoding]::UTF8)
            foreach ($line in $dLines) {
                $trimmed = $line.Trim()
                if ($trimmed -and -not $trimmed.StartsWith("#")) {
                    $parts = if ($trimmed.Contains(",")) { $trimmed.Split(",", 2) } else { $trimmed.Split("|", 2) }
                    if ($parts.Count -ge 2) {
                        $obj = [PSCustomObject]@{
                            Drive = $parts[0].Trim()
                            Path  = $parts[1].Trim()
                        }
                        $newList.Add($obj)
                    }
                }
            }
            $global:DrivesList = $newList
            $global:DrivesLastWriteUtc = $lastWrite
            return $true
        } catch { return $false }
    }
    return $false
}
