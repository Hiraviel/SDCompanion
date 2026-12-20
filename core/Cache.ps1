# ==============================================================================
# Module: core/Cache.ps1
# Purpose: Lock-resilient data caching in data/ with legacy root migration
# ==============================================================================

$script:CommandHeaderRegex = [regex]::new(
    '^\[([^|\]]+)\|([^\]]+)\]$',
    [System.Text.RegularExpressions.RegexOptions]::Compiled
)

function Read-AllTextShared {
    param([Parameter(Mandatory = $true)][string]$Path)
    $fs = [System.IO.FileStream]::new(
        $Path,
        [System.IO.FileMode]::Open,
        [System.IO.FileAccess]::Read,
        [System.IO.FileShare]::ReadWrite
    )
    try {
        $sr = [System.IO.StreamReader]::new($fs, [System.Text.Encoding]::UTF8, $true)
        try {
            return $sr.ReadToEnd()
        } finally {
            $sr.Dispose()
        }
    } finally {
        $fs.Dispose()
    }
}

function Move-LegacyDataFile {
    param(
        [Parameter(Mandatory = $true)][string]$RootDir,
        [Parameter(Mandatory = $true)][string]$DataDir,
        [Parameter(Mandatory = $true)][string]$FileName
    )
    $legacy = Join-Path $RootDir $FileName
    $target = Join-Path $DataDir $FileName
    if ((Test-Path $legacy) -and -not (Test-Path $target)) {
        try {
            Move-Item -Path $legacy -Destination $target -Force
        } catch {
            Write-CompanionLog -Level "WARN" -Message "Could not migrate $FileName to data/: $($_.Exception.Message)"
        }
    }
}

function Initialize-DataCache {
    param([Parameter(Mandatory = $true)][string]$BaseDir)

    $dataDir = Join-Path $BaseDir "data"
    if (-not (Test-Path $dataDir)) {
        New-Item -Path $dataDir -ItemType Directory -Force | Out-Null
    }

    foreach ($fn in @("templates.txt", "templates.md", "templates.cfg", "transfers.txt", "kbs.txt", "drives.txt", "commands.txt", "links.txt", "theme.cfg")) {
        Move-LegacyDataFile -RootDir $BaseDir -DataDir $dataDir -FileName $fn
    }

    $tplTxt = Join-Path $dataDir "templates.txt"
    $tplMd  = Join-Path $dataDir "templates.md"
    $tplFile = if (Test-Path $tplTxt) { $tplTxt } else { $tplMd }

    $script:CacheState = @{
        BaseDir             = $BaseDir
        DataDir             = $dataDir
        TemplateFile        = $tplFile
        TemplateConfigFile  = Join-Path $dataDir "templates.cfg"
        MaxVisibleTemplates = 8
        TransfersFile       = Join-Path $dataDir "transfers.txt"
        KbsFile             = Join-Path $dataDir "kbs.txt"
        DrivesFile          = Join-Path $dataDir "drives.txt"
        CommandsFile        = Join-Path $dataDir "commands.txt"
        LinksFile           = Join-Path $dataDir "links.txt"
        TimerCfgFile        = Join-Path $dataDir "timer.cfg"
        DeadAirCfgFile      = Join-Path $dataDir "dead_air.cfg"
        DeadAirLogFile      = Join-Path (Join-Path $BaseDir "logs") "dead_air.log"
        Templates           = @{}
        OutageTemplate      = $null
        TransfersList       = [System.Collections.Generic.List[PSObject]]::new()
        KbsList             = [System.Collections.Generic.List[PSObject]]::new()
        DrivesList          = [System.Collections.Generic.List[PSObject]]::new()
        CommandsList        = [System.Collections.Generic.List[PSObject]]::new()
        LinksList           = [System.Collections.Generic.List[PSObject]]::new()
        LastWrites          = @{
            Templates = [datetime]::MinValue
            Transfers = [datetime]::MinValue
            Kbs       = [datetime]::MinValue
            Drives    = [datetime]::MinValue
            Commands  = [datetime]::MinValue
            Links     = [datetime]::MinValue
        }
    }
}

function Load-TemplatesData {
    param([bool]$Force = $false)

    $file = $script:CacheState.TemplateFile
    if (-not (Test-Path $file)) {
        $mdFallback = Join-Path $script:CacheState.DataDir "templates.md"
        if (Test-Path $mdFallback) {
            $file = $mdFallback
            $script:CacheState.TemplateFile = $file
        } else {
            return $false
        }
    }

    try {
        $lastWrite = (Get-Item $file).LastWriteTimeUtc
        if (-not $Force -and $lastWrite -eq $script:CacheState.LastWrites.Templates -and $script:CacheState.Templates.Count -gt 0) {
            return $false
        }

        $rawText = Read-AllTextShared -Path $file
        $parsedEntries = [SDTool.TemplateParser]::Parse($rawText)

        $newTemplates = @{}
        $newOutage = $null

        foreach ($entry in $parsedEntries) {
            $itemData = @{
                Alias  = $entry.Alias
                Header = $entry.Header
                Body   = $entry.Body
                Lines  = $entry.Lines
            }
            if ($entry.Tag -eq "OUTAGE") {
                $newOutage = $itemData
            } else {
                $newTemplates[[int]$entry.Tag] = $itemData
            }
        }

        $script:CacheState.Templates = $newTemplates
        $script:CacheState.OutageTemplate = $newOutage
        $script:CacheState.LastWrites.Templates = $lastWrite
        return $true
    } catch {
        Write-CompanionLog -Level "ERROR" -Message "Load-TemplatesData failed: $($_.Exception.Message)"
        return $false
    }
}

function Load-DelimitedData {
    param(
        [Parameter(Mandatory = $true)][string]$CacheKey,
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string]$DefaultContent,
        [Parameter(Mandatory = $true)][string]$Col1Name,
        [Parameter(Mandatory = $true)][string]$Col2Name,
        [bool]$Force = $false
    )

    if (-not (Test-Path $FilePath)) {
        try {
            [System.IO.File]::WriteAllText($FilePath, $DefaultContent, [System.Text.Encoding]::UTF8)
        } catch {
            Write-CompanionLog -Level "ERROR" -Message "Failed creating default '$FilePath': $($_.Exception.Message)"
            return $null
        }
    }

    try {
        $lastWrite = (Get-Item $FilePath).LastWriteTimeUtc
        $existingList = $script:CacheState[$CacheKey]
        if (-not $Force -and $lastWrite -eq $script:CacheState.LastWrites[$CacheKey] -and $existingList -and $existingList.Count -gt 0) {
            return $existingList
        }

        $newList = [System.Collections.Generic.List[PSObject]]::new()
        $rawContent = Read-AllTextShared -Path $FilePath
        $lines = $rawContent -split "\r?\n"
        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ($trimmed -and -not $trimmed.StartsWith("#")) {
                $parts = if ($trimmed.Contains(",")) { $trimmed.Split(",", 2) } else { $trimmed.Split("|", 2) }
                if ($parts.Count -ge 2) {
                    $obj = [PSCustomObject]@{
                        $Col1Name = $parts[0].Trim()
                        $Col2Name = $parts[1].Trim()
                    }
                    $newList.Add($obj)
                }
            }
        }
        $script:CacheState[$CacheKey] = $newList
        $script:CacheState.LastWrites[$CacheKey] = $lastWrite
        return $newList
    } catch {
        Write-CompanionLog -Level "ERROR" -Message "Load-DelimitedData($CacheKey) failed: $($_.Exception.Message)"
        return $script:CacheState[$CacheKey]
    }
}

function Load-TransfersData {
    param([bool]$Force = $false)
    $list = Load-DelimitedData -CacheKey "Transfers" `
        -FilePath $script:CacheState.TransfersFile `
        -DefaultContent "# Format: Topic / Software, Transfer Target`r`n" `
        -Col1Name "Item" -Col2Name "Target" -Force $Force
    $script:CacheState.TransfersList = $list
    return $list
}

function Load-KbsData {
    param([bool]$Force = $false)
    $list = Load-DelimitedData -CacheKey "Kbs" `
        -FilePath $script:CacheState.KbsFile `
        -DefaultContent "# Format: KB Number, Topic / Description`r`n" `
        -Col1Name "KbNumber" -Col2Name "Desc" -Force $Force
    $script:CacheState.KbsList = $list
    return $list
}

function Load-DrivesData {
    param([bool]$Force = $false)
    $list = Load-DelimitedData -CacheKey "Drives" `
        -FilePath $script:CacheState.DrivesFile `
        -DefaultContent "# Format: Drive Letter, Network UNC Path`r`n" `
        -Col1Name "Drive" -Col2Name "Path" -Force $Force
    $script:CacheState.DrivesList = $list
    return $list
}

function Load-LinksData {
    param([bool]$Force = $false)
    $file = $script:CacheState.LinksFile
    if (-not (Test-Path $file)) {
        $defaultLinks = "# Format: Portal / Tool Name, https://url[, Folder/Subfolder]`r`n# Add your internal IT support portals below.`r`nGoogle Search, https://www.google.com`r`n"
        try {
            [System.IO.File]::WriteAllText($file, $defaultLinks, [System.Text.Encoding]::UTF8)
        } catch {
            Write-CompanionLog -Level "ERROR" -Message "Failed creating default links.txt: $($_.Exception.Message)"
            return $script:CacheState.LinksList
        }
    }

    try {
        $lastWrite = (Get-Item $file).LastWriteTimeUtc
        if (-not $Force -and $lastWrite -eq $script:CacheState.LastWrites.Links -and $script:CacheState.LinksList -and $script:CacheState.LinksList.Count -gt 0) {
            return $script:CacheState.LinksList
        }

        $newList = [System.Collections.Generic.List[PSObject]]::new()
        $rawContent = Read-AllTextShared -Path $file
        $lines = $rawContent -split "\r?\n"
        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ($trimmed -and -not $trimmed.StartsWith("#")) {
                $parts = if ($trimmed.Contains(",")) { $trimmed.Split(",", 3) } else { $trimmed.Split("|", 3) }
                if ($parts.Count -ge 2) {
                    $folderVal = if ($parts.Count -ge 3) { $parts[2].Trim() } else { "" }
                    $newList.Add([PSCustomObject]@{
                        Name   = $parts[0].Trim()
                        Url    = $parts[1].Trim()
                        Folder = $folderVal
                    })
                }
            }
        }
        $script:CacheState.LinksList = $newList
        $script:CacheState.LastWrites.Links = $lastWrite
        return $newList
    } catch {
        Write-CompanionLog -Level "ERROR" -Message "Load-LinksData failed: $($_.Exception.Message)"
        return $script:CacheState.LinksList
    }
}

function Save-LinksData {
    param([Parameter(Mandatory = $true)]$Entries)
    $file = $script:CacheState.LinksFile
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine("# Format: Portal / Tool Name, https://url[, Folder/Subfolder]")
    foreach ($e in @($Entries)) {
        if (-not $e -or [string]::IsNullOrWhiteSpace($e.Url)) { continue }
        $safeName = ([string]$e.Name).Replace(",", " ").Trim()
        $safeUrl  = ([string]$e.Url).Trim()
        $safeFld  = if ($e.Folder) { ([string]$e.Folder).Replace(",", " ").Trim() } else { "" }
        if ($safeFld) {
            [void]$sb.AppendLine("$safeName, $safeUrl, $safeFld")
        } else {
            [void]$sb.AppendLine("$safeName, $safeUrl")
        }
    }
    [System.IO.File]::WriteAllText($file, $sb.ToString(), [System.Text.Encoding]::UTF8)
    return (Load-LinksData -Force $true)
}

function Import-BookmarksFile {
    param([Parameter(Mandatory = $true)][string]$HtmlPath)
    $html = Read-AllTextShared -Path $HtmlPath
    $parsed = [SDTool.BookmarkCodec]::ParseNetscapeHtml($html)
    $existing = @(Load-LinksData -Force $true)

    $seenUrls = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $merged = [System.Collections.Generic.List[PSObject]]::new()
    foreach ($item in $existing) {
        if ($item -and $item.Url -and $seenUrls.Add($item.Url.Trim())) {
            $merged.Add($item)
        }
    }

    $addedCount = 0
    foreach ($b in $parsed) {
        if ($b -and (Test-SafeHttpUrl -Url $b.Url) -and $seenUrls.Add($b.Url.Trim())) {
            $merged.Add([PSCustomObject]@{
                Name   = $b.Name
                Url    = $b.Url
                Folder = $b.Folder
            })
            $addedCount++
        }
    }

    [void](Save-LinksData -Entries $merged)
    return $addedCount
}

function Export-BookmarksFile {
    param([Parameter(Mandatory = $true)][string]$HtmlPath)
    $existing = @(Load-LinksData -Force $true)
    $list = [System.Collections.Generic.List[SDTool.BookmarkEntry]]::new()
    foreach ($item in $existing) {
        if ($item -and (Test-SafeHttpUrl -Url $item.Url)) {
            $be = New-Object SDTool.BookmarkEntry
            $be.Name   = [string]$item.Name
            $be.Url    = [string]$item.Url
            $be.Folder = if ($item.Folder) { [string]$item.Folder } else { "" }
            $list.Add($be)
        }
    }
    $html = [SDTool.BookmarkCodec]::BuildNetscapeHtml($list.ToArray())
    [System.IO.File]::WriteAllText($HtmlPath, $html, [System.Text.Encoding]::UTF8)
    return $list.Count
}

function Load-CommandsData {
    param([bool]$Force = $false)
    $file = $script:CacheState.CommandsFile

    if (-not (Test-Path $file)) {
        $defaultCmds = "# Format: [Problem / Category | Short function description]`r`n[Network & DNS Reset | Flushes DNS and renews IP]`r`nipconfig /flushdns`r`n"
        try {
            [System.IO.File]::WriteAllText($file, $defaultCmds, [System.Text.Encoding]::UTF8)
        } catch {
            Write-CompanionLog -Level "ERROR" -Message "Failed creating default commands.txt: $($_.Exception.Message)"
            return $script:CacheState.CommandsList
        }
    }

    try {
        $lastWrite = (Get-Item $file).LastWriteTimeUtc
        if (-not $Force -and $lastWrite -eq $script:CacheState.LastWrites.Commands -and $script:CacheState.CommandsList.Count -gt 0) {
            return $script:CacheState.CommandsList
        }

        $newList = [System.Collections.Generic.List[PSObject]]::new()
        $rawText = Read-AllTextShared -Path $file
        $lines = $rawText -split "\r?\n"

        $curCategory = $null
        $curPurpose  = $null
        $curCmds     = [System.Collections.Generic.List[string]]::new()

        $flushBlock = {
            if ($curCategory -and $curCmds.Count -gt 0) {
                $newList.Add([PSCustomObject]@{
                    Category = $curCategory
                    Purpose  = $curPurpose
                    Commands = $curCmds.ToArray()
                    OneLiner = ($curCmds -join " && ")
                })
            }
        }

        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if (-not $trimmed -or $trimmed.StartsWith("#")) { continue }

            $m = $script:CommandHeaderRegex.Match($trimmed)
            if ($m.Success) {
                & $flushBlock
                $curCategory = $m.Groups[1].Value.Trim()
                $curPurpose  = $m.Groups[2].Value.Trim()
                $curCmds     = [System.Collections.Generic.List[string]]::new()
            } elseif ($curCategory) {
                $curCmds.Add($trimmed)
            }
        }
        & $flushBlock

        $script:CacheState.CommandsList = $newList
        $script:CacheState.LastWrites.Commands = $lastWrite
        return $newList
    } catch {
        Write-CompanionLog -Level "ERROR" -Message "Load-CommandsData failed: $($_.Exception.Message)"
        return $script:CacheState.CommandsList
    }
}

function Load-MaxVisibleTemplates {
    $cfg = $script:CacheState.TemplateConfigFile
    $val = 8
    if ($cfg -and (Test-Path $cfg)) {
        try {
            $raw = (Read-AllTextShared -Path $cfg).Trim()
            $parsed = 0
            if ([int]::TryParse($raw, [ref]$parsed)) {
                $val = [Math]::Max(1, [Math]::Min(10, $parsed))
            }
        } catch {
            Write-CompanionLog -Level "WARN" -Message "Failed reading templates.cfg: $($_.Exception.Message)"
        }
    }
    $script:CacheState.MaxVisibleTemplates = $val
    return $val
}

function Set-MaxVisibleTemplates {
    param([int]$Count)
    $clamped = [Math]::Max(1, [Math]::Min(10, $Count))
    $script:CacheState.MaxVisibleTemplates = $clamped
    $cfg = $script:CacheState.TemplateConfigFile
    if ($cfg) {
        try {
            [System.IO.File]::WriteAllText($cfg, [string]$clamped, [System.Text.Encoding]::UTF8)
        } catch {
            Write-CompanionLog -Level "WARN" -Message "Failed saving templates.cfg: $($_.Exception.Message)"
        }
    }
    return $clamped
}

function Load-TimerConfig {
    $cfgFile = $script:CacheState.TimerCfgFile
    $legacyFile = $script:CacheState.DeadAirCfgFile
    $waitMin = 5
    $deadAirMin = 3
    $alertsEnabled = $true

    if ($cfgFile -and -not (Test-Path $cfgFile)) {
        if ($legacyFile -and (Test-Path $legacyFile)) {
            try {
                $rawLeg = Read-AllTextShared -Path $legacyFile
                foreach ($line in ($rawLeg -split "\r?\n")) {
                    if ($line.Trim() -match '^IntervalMinutes\s*=\s*(\d+)$') {
                        $deadAirMin = [Math]::Max(1, [Math]::Min(30, [int]$Matches[1]))
                    }
                }
            } catch {
                Write-CompanionLog -Level "WARN" -Message "Failed migrating dead_air.cfg: $($_.Exception.Message)"
            }
        }
        [void](Save-TimerConfig -WaitMinutes $waitMin -DeadAirMinutes $deadAirMin -DeadAirAlerts $alertsEnabled)
        return [PSCustomObject]@{ WaitMinutes = $waitMin; DeadAirMinutes = $deadAirMin; DeadAirAlerts = $alertsEnabled }
    }

    if ($cfgFile -and (Test-Path $cfgFile)) {
        try {
            $raw = Read-AllTextShared -Path $cfgFile
            foreach ($line in ($raw -split "\r?\n")) {
                $t = $line.Trim()
                if (-not $t -or $t.StartsWith("#")) { continue }
                if ($t -match '^WaitMinutes\s*=\s*(\d+)$') {
                    $waitMin = [Math]::Max(1, [Math]::Min(30, [int]$Matches[1]))
                } elseif ($t -match '^DeadAirMinutes\s*=\s*(\d+)$') {
                    $deadAirMin = [Math]::Max(1, [Math]::Min(30, [int]$Matches[1]))
                } elseif ($t -match '^DeadAirAlerts\s*=\s*(true|false|1|0)$') {
                    $v = $Matches[1].ToLowerInvariant()
                    $alertsEnabled = ($v -eq "true" -or $v -eq "1")
                }
            }
        } catch {
            Write-CompanionLog -Level "WARN" -Message "Failed reading timer.cfg: $($_.Exception.Message)"
        }
    }

    return [PSCustomObject]@{ WaitMinutes = $waitMin; DeadAirMinutes = $deadAirMin; DeadAirAlerts = $alertsEnabled }
}

function Save-TimerConfig {
    param(
        [Parameter(Mandatory = $true)][int]$WaitMinutes,
        [Parameter(Mandatory = $true)][int]$DeadAirMinutes,
        [bool]$DeadAirAlerts = $true
    )
    $w = [Math]::Max(1, [Math]::Min(30, $WaitMinutes))
    $d = [Math]::Max(1, [Math]::Min(30, $DeadAirMinutes))
    $aStr = if ($DeadAirAlerts) { "true" } else { "false" }
    $cfgFile = $script:CacheState.TimerCfgFile
    if ($cfgFile) {
        try {
            $body = "# Timer intervals in minutes (1 to 30) and Dead Air alert toggle`r`nWaitMinutes=$w`r`nDeadAirMinutes=$d`r`nDeadAirAlerts=$aStr`r`n"
            [System.IO.File]::WriteAllText($cfgFile, $body, [System.Text.Encoding]::UTF8)
        } catch {
            Write-CompanionLog -Level "WARN" -Message "Failed saving timer.cfg: $($_.Exception.Message)"
        }
    }
    return [PSCustomObject]@{ WaitMinutes = $w; DeadAirMinutes = $d; DeadAirAlerts = $DeadAirAlerts }
}

function Load-DeadAirIntervalMinutes {
    return (Load-TimerConfig).DeadAirMinutes
}

function Save-DeadAirIntervalMinutes {
    param([Parameter(Mandatory = $true)][int]$Minutes)
    $cur = Load-TimerConfig
    $saved = Save-TimerConfig -WaitMinutes $cur.WaitMinutes -DeadAirMinutes $Minutes -DeadAirAlerts $cur.DeadAirAlerts
    return $saved.DeadAirMinutes
}

function Write-DeadAirSessionLog {
    param(
        [Parameter(Mandatory = $true)][datetime]$StartTime,
        [Parameter(Mandatory = $true)][datetime]$EndTime,
        [Parameter(Mandatory = $true)][int]$Count,
        [Parameter(Mandatory = $true)][int]$IntervalMinutes
    )
    $logFile = $script:CacheState.DeadAirLogFile
    if (-not $logFile) { return }
    try {
        $dir = [System.IO.Path]::GetDirectoryName($logFile)
        if ($dir -and -not (Test-Path $dir)) {
            New-Item -Path $dir -ItemType Directory -Force | Out-Null
        }
        $line = "{0} | Start: {1} | End: {2} | DeadAir_Count: {3} | Interval: {4}m`r`n" -f `
            $StartTime.ToString("yyyy-MM-dd"),
            $StartTime.ToString("HH:mm:ss"),
            $EndTime.ToString("HH:mm:ss"),
            $Count,
            $IntervalMinutes
        [System.IO.File]::AppendAllText($logFile, $line, [System.Text.Encoding]::UTF8)
    } catch {
        Write-CompanionLog -Level "ERROR" -Message "Failed writing dead_air.log: $($_.Exception.Message)"
    }
}
