# ==============================================================================
# Pester v5 Unit Tests for SD Companion
# Run: Invoke-Pester -Path .\tests\Companion.Tests.ps1
# ==============================================================================

BeforeAll {
    $root = Split-Path -Parent $PSScriptRoot
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    . (Join-Path $root "core\Logger.ps1")
    . (Join-Path $root "core\Security.ps1")
    . (Join-Path $root "core\Win32.ps1")
    . (Join-Path $root "core\Clipboard.ps1")
    . (Join-Path $root "core\Cache.ps1")
    . (Join-Path $root "ui\Controls.ps1")
}

Describe "Security - Test-ValidNetworkTarget" {
    It "Accepts valid IPv4 and IPv6 addresses" {
        Test-ValidNetworkTarget "10.20.30.40" | Should -BeTrue
        Test-ValidNetworkTarget "8.8.8.8" | Should -BeTrue
        Test-ValidNetworkTarget "2001:4860:4860::8888" | Should -BeTrue
    }

    It "Accepts valid hostnames" {
        Test-ValidNetworkTarget "gateway.corp.local" | Should -BeTrue
        Test-ValidNetworkTarget "router-01" | Should -BeTrue
    }

    It "Rejects command, URL, and argument injection payloads" {
        Test-ValidNetworkTarget "8.8.8.8 & calc.exe" | Should -BeFalse
        Test-ValidNetworkTarget "8.8.8.8 -t" | Should -BeFalse
        Test-ValidNetworkTarget "127.0.0.1;whoami" | Should -BeFalse
        Test-ValidNetworkTarget "https://example.com" | Should -BeFalse
        Test-ValidNetworkTarget "0.0.0.0" | Should -BeFalse
        Test-ValidNetworkTarget "" | Should -BeFalse
    }
}

Describe "Security - Test-SafeChildPath" {
    It "Allows paths inside base directory and blocks traversal" {
        $base = "C:\Tools\Companion"
        Test-SafeChildPath -BaseDir $base -TargetPath "C:\Tools\Companion\kbs.txt" | Should -BeTrue
        Test-SafeChildPath -BaseDir $base -TargetPath "C:\Windows\System32\cmd.exe" | Should -BeFalse
        Test-SafeChildPath -BaseDir $base -TargetPath "C:\Tools\Companion\..\secret.txt" | Should -BeFalse
    }
}

Describe "Win32 - SDTool.PasswordGenerator" {
    It "Enforces length bounds (11..30 base + 1 special)" {
        ([SDTool.PasswordGenerator]::Generate(5)).Length | Should -Be 12
        ([SDTool.PasswordGenerator]::Generate(15)).Length | Should -Be 16
        ([SDTool.PasswordGenerator]::Generate(99)).Length | Should -Be 31
    }

    It "Starts with uppercase and ends with allowed special char" {
        $pwd = [SDTool.PasswordGenerator]::Generate(12)
        $pwd[0] -cmatch '^[A-Z]$' | Should -BeTrue
        $pwd[-1] -match '^[!=?]$' | Should -BeTrue
    }

    It "Produces NATO phonetic breakdown" {
        $phonetic = [SDTool.PasswordGenerator]::GetPhoneticBreakdown("A1!", $false)
        $phonetic | Should -Match "ALPHA \[UPPERCASE\]"
        $phonetic | Should -Match "One \(1\)"
        $phonetic | Should -Match "Exclamation Point \(!\)"
    }
}

Describe "Cache - Concurrent Read & Parsing" {
    It "Parses templates and delimited data even when file is open with ReadWrite share" {
        $tmp = Join-Path $TestDrive "companion_test"
        New-Item -Path $tmp -ItemType Directory -Force | Out-Null
        $kbFile = Join-Path $tmp "kbs.txt"
        [System.IO.File]::WriteAllText((Join-Path $tmp "templates.md"), "[01] Greeting`r`nHello world`r`n[OUTAGE] Net`r`nLine 1", [System.Text.Encoding]::UTF8)
        [System.IO.File]::WriteAllText($kbFile, "# comment`r`nKB001, Reset Password", [System.Text.Encoding]::UTF8)

        $lockStream = [System.IO.FileStream]::new($kbFile, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::ReadWrite)
        try {
            Initialize-DataCache -BaseDir $tmp
            (Load-TemplatesData -Force $true) | Should -BeTrue
            $script:CacheState.Templates[1].Header | Should -Be "Greeting"
            $script:CacheState.OutageTemplate.Body | Should -Be "Line 1"

            $kbs = Load-KbsData -Force $true
            $kbs.Count | Should -Be 1
            $kbs[0].KbNumber | Should -Be "KB001"
        } finally {
            $lockStream.Dispose()
        }
    }
}

Describe "UI - Get-ClampedScreenLocation" {
    It "Returns a Point within primary screen working area" {
        $wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
        $pt = Get-ClampedScreenLocation -DesiredLocation (New-Object System.Drawing.Point(($wa.Right + 500), ($wa.Bottom + 500))) -FormSize (New-Object System.Drawing.Size(200, 200))
        $pt.X | Should -BeLessOrEqual ($wa.Right - 200)
        $pt.Y | Should -BeLessOrEqual ($wa.Bottom - 200)
        $pt.X | Should -BeGreaterOrEqual $wa.Left
        $pt.Y | Should -BeGreaterOrEqual $wa.Top
    }
}

Describe "Cache - Templates 1..10 & MaxVisibleTemplates" {
    It "Parses [10] and clamps MaxVisibleTemplates between 1 and 10" {
        $tmp = Join-Path $TestDrive "tpl_10_test"
        New-Item -Path $tmp -ItemType Directory -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $tmp "templates.md"), "[01] One`r`nA`r`n[10] Ten`r`nZ", [System.Text.Encoding]::UTF8)

        Initialize-DataCache -BaseDir $tmp
        (Load-TemplatesData -Force $true) | Should -BeTrue
        $script:CacheState.Templates[1].Header  | Should -Be "One"
        $script:CacheState.Templates[10].Header | Should -Be "Ten"

        (Set-MaxVisibleTemplates 0)  | Should -Be 1
        (Set-MaxVisibleTemplates 99) | Should -Be 10
        (Set-MaxVisibleTemplates 6)  | Should -Be 6
        (Load-MaxVisibleTemplates)   | Should -Be 6
    }
}

Describe "Win32 - TemplateParser Alias & ClipboardHistory" {
    It "Parses [01|MFA] short alias and [10] tags in C#" {
        $raw = "[01|MFA] MFA Reset`r`nStep 1`r`n[10|VPN] VPN Issue`r`nStep 2"
        $parsed = [SDTool.TemplateParser]::Parse($raw)
        $parsed.Count | Should -Be 2
        $parsed[0].Tag | Should -Be "01"
        $parsed[0].Alias | Should -Be "MFA"
        $parsed[1].Tag | Should -Be "10"
        $parsed[1].Alias | Should -Be "VPN"
    }

    It "Maintains bounded deduplicated ClipboardHistory of max 5 items" {
        [SDTool.ClipboardHistory]::Clear()
        1..7 | ForEach-Object {
            [SDTool.ClipboardHistory]::Add("T$_", "Text $_", $null, $false)
        }
        [SDTool.ClipboardHistory]::Count | Should -Be 5
        $all = [SDTool.ClipboardHistory]::GetAll()
        $all[0].Text | Should -Be "Text 7"
        $all[4].Text | Should -Be "Text 3"
    }
}

Describe "Security - Test-SafeHttpUrl" {
    It "Allows http and https URLs and rejects unsafe schemes" {
        Test-SafeHttpUrl "https://www.google.com" | Should -BeTrue
        Test-SafeHttpUrl "http://localhost:8080/status" | Should -BeTrue
        Test-SafeHttpUrl "javascript:alert(1)" | Should -BeFalse
        Test-SafeHttpUrl "file:///C:/Windows/System32/cmd.exe" | Should -BeFalse
        Test-SafeHttpUrl "" | Should -BeFalse
    }
}

Describe "Cache - Commands & Links in data/" {
    It "Parses commands.txt blocks and links.txt safely" {
        $tmp = Join-Path $TestDrive "cmd_links_test"
        $dataSub = Join-Path $tmp "data"
        New-Item -Path $dataSub -ItemType Directory -Force | Out-Null

        [System.IO.File]::WriteAllText((Join-Path $dataSub "commands.txt"), "[Spooler | Reset spooler]`r`nnet stop spooler`r`nnet start spooler`r`n", [System.Text.Encoding]::UTF8)
        Initialize-DataCache -BaseDir $tmp

        $cmds = Load-CommandsData -Force $true
        $cmds.Count | Should -Be 1
        $cmds[0].Category | Should -Be "Spooler"
        $cmds[0].Commands.Count | Should -Be 2
        $cmds[0].OneLiner | Should -Be "net stop spooler && net start spooler"

        $links = Load-LinksData -Force $true
        $links.Count | Should -Be 1
        $links[0].Url | Should -Be "https://www.google.com"
    }
}

Describe "Win32 & Cache - Bookmarks Import / Export" {
    It "Imports Netscape HTML as flat links, filters unsafe schemes, and exports folders back" {
        $tmp = Join-Path $TestDrive "bm_test"
        $dataSub = Join-Path $tmp "data"
        New-Item -Path $dataSub -ItemType Directory -Force | Out-Null

        $sampleHtml = @"
<!DOCTYPE NETSCAPE-Bookmark-file-1>
<DL><p>
    <DT><H3>Work</H3>
    <DL><p>
        <DT><H3>Tickets</H3>
        <DL><p>
            <DT><A HREF="https://portal.example.com/sn">Service Portal</A>
            <DT><A HREF="javascript:alert(1)">Bad Link</A>
        </DL><p>
    </DL><p>
    <DT><A HREF="https://docs.example.com">Docs</A>
</DL><p>
"@
        $inHtml  = Join-Path $tmp "in_bookmarks.html"
        $outHtml = Join-Path $tmp "out_bookmarks.html"
        [System.IO.File]::WriteAllText($inHtml, $sampleHtml, [System.Text.Encoding]::UTF8)

        Initialize-DataCache -BaseDir $tmp
        $added = Import-BookmarksFile -HtmlPath $inHtml
        $added | Should -Be 2

        $links = @(Load-LinksData -Force $true)
        $links.Count | Should -Be 3  # Google Search default + 2 imported
        ($links | Where-Object { $_.Name -eq "Service Portal" }).Folder | Should -Be "Work/Tickets"

        $exportedCount = Export-BookmarksFile -HtmlPath $outHtml
        $exportedCount | Should -Be 3
        $outText = [System.IO.File]::ReadAllText($outHtml, [System.Text.Encoding]::UTF8)
        $outText | Should -Match "<H3>Work</H3>"
        $outText | Should -Match "<H3>Tickets</H3>"
        $outText | Should -Match "https://portal.example.com/sn"
        $outText | Should -Not -Match "javascript:alert"
    }
}

Describe "Cache - No Dead Air Config & Session Log" {
    It "Creates default dead_air.cfg with 3 minutes, clamps 1..15, and logs sessions" {
        $tmp = Join-Path $TestDrive "deadair_test"
        New-Item -Path (Join-Path $tmp "data") -ItemType Directory -Force | Out-Null
        Initialize-DataCache -BaseDir $tmp

        (Load-DeadAirIntervalMinutes) | Should -Be 3
        (Save-DeadAirIntervalMinutes -Minutes 35) | Should -Be 30
        (Load-DeadAirIntervalMinutes) | Should -Be 30
        (Save-DeadAirIntervalMinutes -Minutes 0) | Should -Be 1
        (Load-DeadAirIntervalMinutes) | Should -Be 1

        $s = [datetime]::new(2026, 12, 18, 14, 0, 0)
        $e = [datetime]::new(2026, 12, 18, 14, 9, 5)
        Write-DeadAirSessionLog -StartTime $s -EndTime $e -Count 3 -IntervalMinutes 3

        $logPath = Join-Path (Join-Path $tmp "logs") "dead_air.log"
        Test-Path $logPath | Should -BeTrue
        $logText = [System.IO.File]::ReadAllText($logPath, [System.Text.Encoding]::UTF8)
        $logText | Should -Match "2026-12-18 \| Start: 14:00:00 \| End: 14:09:05 \| DeadAir_Count: 3 \| Interval: 3m"
    }
}

Describe "Win32 - RangeScanner Validation & Localhost Scan" {
    It "Rejects invalid octets or reversed range and scans 127.0.0.1-1" {
        $scanner = New-Object SDTool.RangeScanner
        { $scanner.StartScan(10, 0, 0, 50, 10) } | Should -Throw
        { $scanner.StartScan(300, 0, 0, 1, 5) } | Should -Throw

        $scanner.StartScan(127, 0, 0, 1, 1)
        $deadline = [DateTime]::UtcNow.AddSeconds(5)
        while ($scanner.IsRunning -and [DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 50
        }
        $snap = @($scanner.GetSnapshot())
        $snap.Count | Should -Be 1
        $snap[0].Ip | Should -Be "127.0.0.1"
        $snap[0].IsOnline | Should -BeTrue
    }
}

Describe "Win32 - OutagePinger Parallel ICMP" {
    It "Pings 127.0.0.1 in parallel and builds ordered report" {
        $op = New-Object SDTool.OutagePinger
        $op.Start([string[]]@("--- 1. Pinging WAN IP: 127.0.0.1 ---"), [string[]]@("127.0.0.1"))
        $deadline = [DateTime]::UtcNow.AddSeconds(10)
        while ($op.IsRunning -and [DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 50
        }
        $rep = @($op.GetOrderedReport())
        ($rep -join "`n") | Should -Match "Reply from 127.0.0.1"
        ($rep -join "`n") | Should -Match "Sent = 4, Received = 4, Lost = 0"
    }
}
