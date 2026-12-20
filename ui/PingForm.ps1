# ==============================================================================
# Module: ui/PingForm.ps1
# Purpose: Async Network Diagnostics (3-IP Outage Ping & Multi-Threaded IP Range)
# ==============================================================================

function New-PingView {
    param(
        [Parameter(Mandatory = $true)][scriptblock]$OnReturn,
        [Parameter(Mandatory = $true)][scriptblock]$OnExit
    )

    $pingForm = New-Object System.Windows.Forms.Form
    $pingForm.Text = "Outage Diagnostics"
    $pingForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $pingForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $pingForm.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
    $pingForm.TopMost = $true
    $pingForm.ShowInTaskbar = $false
    $pingForm.Size = New-Object System.Drawing.Size(392, 412)
    $pingForm.Padding = New-Object System.Windows.Forms.Padding(8)
    Enable-DoubleBuffering $pingForm

    $pHeader = New-Object System.Windows.Forms.Label
    $pHeader.Text = "PING DIAGNOSTICS (KB0019925)"
    $pHeader.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
    $pHeader.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
    $pHeader.Location = New-Object System.Drawing.Point(10, 8)
    $pHeader.Size = New-Object System.Drawing.Size(220, 20)
    $pingForm.Controls.Add($pHeader)
    Enable-FormDrag $pingForm $pHeader
    Enable-FormDrag $pingForm $pingForm

    # Mode Tabs (3-IP Outage | IP Range)
    $btnModeSingle = New-FlatButton -Text "IP Outage" -Width 74 -Height 20 -Location (New-Object System.Drawing.Point(230, 7)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $btnModeRange  = New-FlatButton -Text "IP Range"    -Width 74 -Height 20 -Location (New-Object System.Drawing.Point(308, 7)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $pingForm.Controls.AddRange(@($btnModeSingle, $btnModeRange))

    # --- PANEL 1: 3-IP OUTAGE ---
    $pnlSingle = New-Object System.Windows.Forms.Panel
    $pnlSingle.Location = New-Object System.Drawing.Point(10, 32)
    $pnlSingle.Size = New-Object System.Drawing.Size(372, 290)
    $pingForm.Controls.Add($pnlSingle)

    $lblWan = New-Object System.Windows.Forms.Label
    $lblWan.Text = "1. WAN (Public IP):"
    $lblWan.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $lblWan.Location = New-Object System.Drawing.Point(0, 4)
    $lblWan.Size = New-Object System.Drawing.Size(130, 18)

    $txtWan = New-Object System.Windows.Forms.TextBox
    $txtWan.Location = New-Object System.Drawing.Point(135, 2)
    $txtWan.Width = 235
    $txtWan.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $txtWan.Font = New-Object System.Drawing.Font("Consolas", 8.5)

    $lblLan = New-Object System.Windows.Forms.Label
    $lblLan.Text = "2. LAN (Rivermine IP):"
    $lblLan.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $lblLan.Location = New-Object System.Drawing.Point(0, 30)
    $lblLan.Size = New-Object System.Drawing.Size(130, 18)

    $txtLan = New-Object System.Windows.Forms.TextBox
    $txtLan.Location = New-Object System.Drawing.Point(135, 28)
    $txtLan.Width = 235
    $txtLan.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $txtLan.Font = New-Object System.Drawing.Font("Consolas", 8.5)

    $lblGw = New-Object System.Windows.Forms.Label
    $lblGw.Text = "3. Gateway IP:"
    $lblGw.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $lblGw.Location = New-Object System.Drawing.Point(0, 56)
    $lblGw.Size = New-Object System.Drawing.Size(130, 18)

    $txtGw = New-Object System.Windows.Forms.TextBox
    $txtGw.Location = New-Object System.Drawing.Point(135, 54)
    $txtGw.Width = 235
    $txtGw.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $txtGw.Font = New-Object System.Drawing.Font("Consolas", 8.5)

    $txtConsole = New-Object System.Windows.Forms.TextBox
    $txtConsole.Location = New-Object System.Drawing.Point(0, 84)
    $txtConsole.Size = New-Object System.Drawing.Size(372, 200)
    $txtConsole.Multiline = $true
    $txtConsole.ReadOnly = $true
    $txtConsole.ScrollBars = [System.Windows.Forms.ScrollBars]::Vertical
    $txtConsole.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $txtConsole.Font = New-Object System.Drawing.Font("Consolas", 7.5)

    $pnlSingle.Controls.AddRange(@($lblWan, $txtWan, $lblLan, $txtLan, $lblGw, $txtGw, $txtConsole))

    # --- PANEL 2: IP RANGE SCANNER ---
    $pnlRange = New-Object System.Windows.Forms.Panel
    $pnlRange.Location = New-Object System.Drawing.Point(10, 32)
    $pnlRange.Size = New-Object System.Drawing.Size(372, 290)
    $pnlRange.Visible = $false
    $pingForm.Controls.Add($pnlRange)

    $lblRangeHint = New-Object System.Windows.Forms.Label
    $lblRangeHint.Text = "IPv4 Range (4th octet only, max 255 IPs):"
    $lblRangeHint.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $lblRangeHint.Location = New-Object System.Drawing.Point(0, 2)
    $lblRangeHint.Size = New-Object System.Drawing.Size(372, 16)

    $octFont = New-Object System.Drawing.Font("Consolas", 9, [System.Drawing.FontStyle]::Bold)
    $txtOct1 = New-Object System.Windows.Forms.TextBox; $txtOct1.Location = New-Object System.Drawing.Point(0, 22);   $txtOct1.Size = New-Object System.Drawing.Size(44, 22); $txtOct1.Font = $octFont; $txtOct1.MaxLength = 3; $txtOct1.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center; $txtOct1.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $lblDot1 = New-Object System.Windows.Forms.Label;   $lblDot1.Text = "."; $lblDot1.Location = New-Object System.Drawing.Point(45, 24); $lblDot1.Size = New-Object System.Drawing.Size(10, 18); $lblDot1.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $txtOct2 = New-Object System.Windows.Forms.TextBox; $txtOct2.Location = New-Object System.Drawing.Point(56, 22);  $txtOct2.Size = New-Object System.Drawing.Size(44, 22); $txtOct2.Font = $octFont; $txtOct2.MaxLength = 3; $txtOct2.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center; $txtOct2.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $lblDot2 = New-Object System.Windows.Forms.Label;   $lblDot2.Text = "."; $lblDot2.Location = New-Object System.Drawing.Point(101, 24); $lblDot2.Size = New-Object System.Drawing.Size(10, 18); $lblDot2.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $txtOct3 = New-Object System.Windows.Forms.TextBox; $txtOct3.Location = New-Object System.Drawing.Point(112, 22); $txtOct3.Size = New-Object System.Drawing.Size(44, 22); $txtOct3.Font = $octFont; $txtOct3.MaxLength = 3; $txtOct3.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center; $txtOct3.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $lblDot3 = New-Object System.Windows.Forms.Label;   $lblDot3.Text = "."; $lblDot3.Location = New-Object System.Drawing.Point(157, 24); $lblDot3.Size = New-Object System.Drawing.Size(10, 18); $lblDot3.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $txtOct4S = New-Object System.Windows.Forms.TextBox; $txtOct4S.Location = New-Object System.Drawing.Point(168, 22); $txtOct4S.Size = New-Object System.Drawing.Size(44, 22); $txtOct4S.Font = $octFont; $txtOct4S.MaxLength = 3; $txtOct4S.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center; $txtOct4S.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $lblDash = New-Object System.Windows.Forms.Label;   $lblDash.Text = "-"; $lblDash.Location = New-Object System.Drawing.Point(214, 24); $lblDash.Size = New-Object System.Drawing.Size(14, 18); $lblDash.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $txtOct4E = New-Object System.Windows.Forms.TextBox; $txtOct4E.Location = New-Object System.Drawing.Point(230, 22); $txtOct4E.Size = New-Object System.Drawing.Size(44, 22); $txtOct4E.Font = $octFont; $txtOct4E.MaxLength = 3; $txtOct4E.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center; $txtOct4E.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle

    $btnCopyRange = New-FlatButton -Text "COPY TABLE" -Width 90 -Height 22 -Location (New-Object System.Drawing.Point(282, 22)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    # Filter Toggle: Online (0) | Timeout (0)
    $btnShowOnline  = New-FlatButton -Text "Online (0)"  -Width 182 -Height 22 -Location (New-Object System.Drawing.Point(0, 50)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $btnShowTimeout = New-FlatButton -Text "Timeout (0)" -Width 184 -Height 22 -Location (New-Object System.Drawing.Point(188, 50)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    $lvRange = New-Object System.Windows.Forms.ListView
    $lvRange.Location = New-Object System.Drawing.Point(0, 76)
    $lvRange.Size = New-Object System.Drawing.Size(372, 208)
    $lvRange.View = [System.Windows.Forms.View]::Details
    $lvRange.FullRowSelect = $true
    $lvRange.GridLines = $true
    $lvRange.HeaderStyle = [System.Windows.Forms.ColumnHeaderStyle]::Nonclickable
    $lvRange.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $lvRange.Font = New-Object System.Drawing.Font("Consolas", 8)
    [void]$lvRange.Columns.Add("IP Address", 110)
    [void]$lvRange.Columns.Add("Status", 62)
    [void]$lvRange.Columns.Add("Latency", 62)
    [void]$lvRange.Columns.Add("Hostname", 132)
    Enable-DoubleBuffering $lvRange

    $pnlRange.Controls.AddRange(@(
        $lblRangeHint,
        $txtOct1, $lblDot1, $txtOct2, $lblDot2, $txtOct3, $lblDot3, $txtOct4S, $lblDash, $txtOct4E,
        $btnCopyRange, $btnShowOnline, $btnShowTimeout, $lvRange
    ))

    # Shared Footer Buttons
    $btnStart = New-FlatButton -Text "START PING" -Width 180 -Height 28 `
        -Location (New-Object System.Drawing.Point(10, 330)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold))
    $btnReturn = New-FlatButton -Text "< Return" -Width 90 -Height 28 `
        -Location (New-Object System.Drawing.Point(198, 330)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 8.5))
    $btnExit = New-FlatButton -Text "X Exit" -Width 86 -Height 28 `
        -Location (New-Object System.Drawing.Point(296, 330)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    $lblStatus = New-Object System.Windows.Forms.Label
    $lblStatus.Text = ""
    $lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
    $lblStatus.Location = New-Object System.Drawing.Point(10, 366)
    $lblStatus.Size = New-Object System.Drawing.Size(372, 34)
    $lblStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter

    $pingForm.Controls.AddRange(@($btnStart, $btnReturn, $btnExit, $lblStatus))

    $pingTimer = New-Object System.Windows.Forms.Timer
    $pingTimer.Interval = 10000

    $rangePollTimer = New-Object System.Windows.Forms.Timer
    $rangePollTimer.Interval = 100

    $scanner = New-Object SDTool.RangeScanner
    $outagePinger = New-Object SDTool.OutagePinger
    $outagePollTimer = New-Object System.Windows.Forms.Timer
    $outagePollTimer.Interval = 100

    $view = @{
        Form           = $pingForm
        Header         = $pHeader
        BtnModeSingle  = $btnModeSingle
        BtnModeRange   = $btnModeRange
        PnlSingle      = $pnlSingle
        PnlRange       = $pnlRange
        LblWan         = $lblWan
        TxtWan         = $txtWan
        LblLan         = $lblLan
        TxtLan         = $txtLan
        LblGw          = $lblGw
        TxtGw          = $txtGw
        TxtConsole     = $txtConsole
        LblRangeHint   = $lblRangeHint
        OctetBoxes     = @($txtOct1, $txtOct2, $txtOct3, $txtOct4S, $txtOct4E)
        OctetLabels    = @($lblDot1, $lblDot2, $lblDot3, $lblDash)
        BtnCopyRange   = $btnCopyRange
        BtnShowOnline  = $btnShowOnline
        BtnShowTimeout = $btnShowTimeout
        LvRange        = $lvRange
        BtnStart       = $btnStart
        BtnReturn      = $btnReturn
        BtnExit        = $btnExit
        LblStatus      = $lblStatus
        Timer          = $pingTimer
        RangePollTimer = $rangePollTimer
        Scanner         = $scanner
        OutagePinger    = $outagePinger
        OutagePollTimer = $outagePollTimer
        ActiveProcess   = $null
        IsRunning      = $false
        Mode           = "Single"   # "Single" or "Range"
        RangeFilter    = "Online"   # "Online" or "Timeout"
        RangeResults   = @()
        TargetQueue    = [System.Collections.Generic.Queue[hashtable]]::new()
        ReportLines    = [System.Collections.Generic.List[string]]::new()
        IsCancelled    = $false
        Themes         = $script:Themes
    }

    $syncTabColors = {
        $tKey = Get-CurrentTheme
        $t = if ($view.Themes.ContainsKey($tKey)) { $view.Themes[$tKey] } else { $view.Themes["Dark"] }
        if ($view.Mode -eq "Range") {
            $view.BtnModeRange.BackColor  = $t.BtnStartBg;  $view.BtnModeRange.ForeColor  = $t.BtnStartFg
            $view.BtnModeSingle.BackColor = $t.BtnReturnBg; $view.BtnModeSingle.ForeColor = $t.BtnReturnFg
        } else {
            $view.BtnModeSingle.BackColor = $t.BtnStartBg;  $view.BtnModeSingle.ForeColor = $t.BtnStartFg
            $view.BtnModeRange.BackColor  = $t.BtnReturnBg; $view.BtnModeRange.ForeColor  = $t.BtnReturnFg
        }
        if ($view.RangeFilter -eq "Online") {
            $view.BtnShowOnline.BackColor  = $t.BtnStartBg;  $view.BtnShowOnline.ForeColor  = $t.BtnStartFg
            $view.BtnShowTimeout.BackColor = $t.BtnReturnBg; $view.BtnShowTimeout.ForeColor = $t.BtnReturnFg
        } else {
            $view.BtnShowTimeout.BackColor = $t.BtnStartBg;  $view.BtnShowTimeout.ForeColor = $t.BtnStartFg
            $view.BtnShowOnline.BackColor  = $t.BtnReturnBg; $view.BtnShowOnline.ForeColor  = $t.BtnReturnFg
        }
    }.GetNewClosure()

    $refreshRangeTable = {
        $all = @($view.RangeResults)
        $onlineList  = @($all | Where-Object { $_.IsOnline })
        $timeoutList = @($all | Where-Object { -not $_.IsOnline })

        $view.BtnShowOnline.Text  = "Online ($($onlineList.Count))"
        $view.BtnShowTimeout.Text = "Timeout ($($timeoutList.Count))"

        $toShow = if ($view.RangeFilter -eq "Online") { $onlineList } else { $timeoutList }
        Set-FastListViewItems -ListView $view.LvRange -Items $toShow -Builder {
            param($r)
            $lat = if ($r.IsOnline -and $r.LatencyMs -ge 0) { "$($r.LatencyMs) ms" } else { "-" }
            $lvi = New-Object System.Windows.Forms.ListViewItem([string]$r.Ip)
            [void]$lvi.SubItems.Add([string]$r.Status)
            [void]$lvi.SubItems.Add($lat)
            [void]$lvi.SubItems.Add([string]$r.Hostname)
            $lvi.Tag = $r
            return $lvi
        }
        & $syncTabColors
    }.GetNewClosure()

    $cancelActivePing = {
        $view.IsCancelled = $true
        $view.IsRunning = $false
        $view.TargetQueue.Clear()
        $view.RangePollTimer.Stop()
        $view.OutagePollTimer.Stop()
        $view.Scanner.Cancel()
        $view.OutagePinger.Cancel()
        if ($view.ActiveProcess) {
            try {
                if ($view.ActiveProcess -and -not $view.ActiveProcess.HasExited) {
                    $view.ActiveProcess.Kill()
                }
                $view.ActiveProcess.Dispose()
            } catch {
                Write-CompanionLog -Level "WARN" -Message "Error stopping ping process: $($_.Exception.Message)"
            }
            $view.ActiveProcess = $null
        }
        $view.BtnStart.Text = if ($view.Mode -eq "Range") { "SCAN RANGE" } else { "START PING" }
        $view.BtnStart.Enabled = $true
    }.GetNewClosure()

    $appendConsole = {
        param([string]$Line)
        if ($view.Form.IsDisposed -or $view.IsCancelled) { return }
        $view.TxtConsole.AppendText($Line + "`r`n")
        $view.TxtConsole.ScrollToCaret()
    }.GetNewClosure()

    $onPingOutput = {
        param($sender, $e)
        try {
            if ($e.Data -and $e.Data.Trim().Length -gt 0 -and -not $view.IsCancelled -and -not $view.Form.IsDisposed) {
                $trimmed = $e.Data.Trim()
                [void]$view.ReportLines.Add($trimmed)
                & $appendConsole $trimmed
            }
        } catch {
            Write-CompanionLog -Level "WARN" -Message "Ping output handler warning: $($_.Exception.Message)"
        }
    }.GetNewClosure()

    $onPingExited = {
        param($sender, $e)
        try { if ($sender) { $sender.Dispose() } } catch { }
        $view.ActiveProcess = $null
        if (-not $view.IsCancelled -and -not $view.Form.IsDisposed -and $view.RunNextPing) {
            try {
                & $view.RunNextPing
            } catch {
                Write-CompanionLog -Level "ERROR" -Message "Ping continuation error: $($_.Exception.Message)"
            }
        }
    }.GetNewClosure()

    $runNextPing = {
        if ($view.IsCancelled -or $view.Form.IsDisposed) { return }

        if ($view.TargetQueue.Count -eq 0) {
            & $appendConsole "`r`nTests completed."
            [void]$view.ReportLines.Add("Tests completed.")
            [void](Set-ClipboardSingleSpaced $view.ReportLines)
            $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
            $view.LblStatus.Text = "Copied to clipboard!"
            $view.IsRunning = $false
            $view.BtnStart.Text = "START PING"
            $view.ActiveProcess = $null
            return
        }

        $next = $view.TargetQueue.Dequeue()
        & $appendConsole "`r`n$($next.Header)"
        [void]$view.ReportLines.Add($next.Header)

        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = (Join-Path $env:SystemRoot "System32\PING.EXE")
        if (-not (Test-Path $psi.FileName)) { $psi.FileName = "ping.exe" }
        $psi.Arguments = "-n 4 $($next.Target)"
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true

        $proc = New-Object System.Diagnostics.Process
        $proc.StartInfo = $psi
        $proc.EnableRaisingEvents = $true
        $proc.SynchronizingObject = $view.Form

        $proc.add_OutputDataReceived($onPingOutput)
        $proc.add_ErrorDataReceived($onPingOutput)
        $proc.add_Exited($onPingExited)

        $view.ActiveProcess = $proc
        [void]$proc.Start()
        $proc.BeginOutputReadLine()
        $proc.BeginErrorReadLine()
    }.GetNewClosure()

    $view | Add-Member -NotePropertyName RunNextPing -NotePropertyValue $runNextPing -Force

    $outagePollTimer.Add_Tick({
        foreach ($ln in $view.OutagePinger.DrainLiveLines()) {
            & $appendConsole $ln
        }
        if (-not $view.OutagePinger.IsRunning) {
            $view.OutagePollTimer.Stop()
            $view.IsRunning = $false
            $view.BtnStart.Text = "START PING"

            $view.TxtConsole.Clear()
            $view.ReportLines.Clear()
            $view.TxtConsole.AppendText("OUTAGE PING RESULTS (KB0019925)`r`n")
            [void]$view.ReportLines.Add("OUTAGE PING RESULTS (KB0019925)")

            foreach ($rLine in $view.OutagePinger.GetOrderedReport()) {
                & $appendConsole $rLine
                [void]$view.ReportLines.Add($rLine)
            }
            & $appendConsole "`r`nTests completed."
            [void]$view.ReportLines.Add("Tests completed.")
            [void](Set-ClipboardSingleSpaced $view.ReportLines)
            [SDTool.ClipboardHistory]::Add("PING", ($view.ReportLines -join "`r`n"), $view.ReportLines.ToArray(), $true)
            $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
            $view.LblStatus.Text = "Copied to clipboard!"
        }
    }.GetNewClosure())

    $rangePollTimer.Add_Tick({
        $done = $view.Scanner.CompletedCount
        $tot  = $view.Scanner.TotalCount
        if ($view.Scanner.IsRunning) {
            $view.LblStatus.Text = "Scanning IP range... $done / $tot"
        } else {
            $view.RangePollTimer.Stop()
            $view.IsRunning = $false
            $view.BtnStart.Text = "SCAN RANGE"
            $view.RangeResults = @($view.Scanner.GetSnapshot())
            $view.RangeFilter = "Online"
            & $refreshRangeTable
            $onCnt = @($view.RangeResults | Where-Object { $_.IsOnline }).Count
            $toCnt = @($view.RangeResults | Where-Object { -not $_.IsOnline }).Count
            $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
            $view.LblStatus.Text = "Scan complete: $onCnt Online, $toCnt Timeout"
        }
    }.GetNewClosure())

    $switchMode = {
        param([string]$TargetMode)
        if ($view.IsRunning) { & $cancelActivePing }
        $view.Mode = $TargetMode
        $isRange = ($TargetMode -eq "Range")
        $view.PnlSingle.Visible = -not $isRange
        $view.PnlRange.Visible  = $isRange
        $view.BtnStart.Text     = if ($isRange) { "SCAN RANGE" } else { "START PING" }
        $view.LblStatus.Text    = if ($isRange) { "Enter 4 octets + end range (e.g. 10.124.132.1 - 40)" } else { "" }
        & $syncTabColors
    }.GetNewClosure()

    $btnModeSingle.Add_Click({ & $switchMode "Single" }.GetNewClosure())
    $btnModeRange.Add_Click({ & $switchMode "Range" }.GetNewClosure())

    $btnShowOnline.Add_Click({
        $view.RangeFilter = "Online"
        & $refreshRangeTable
    }.GetNewClosure())

    $btnShowTimeout.Add_Click({
        $view.RangeFilter = "Timeout"
        & $refreshRangeTable
    }.GetNewClosure())

    $btnCopyRange.Add_Click({
        $all = @($view.RangeResults)
        $subset = if ($view.RangeFilter -eq "Online") { @($all | Where-Object { $_.IsOnline }) } else { @($all | Where-Object { -not $_.IsOnline }) }
        if ($subset.Count -eq 0) {
            $view.LblStatus.Text = "No rows to copy in $($view.RangeFilter) view"
            return
        }
        $lines = [System.Collections.Generic.List[string]]::new()
        [void]$lines.Add("IP RANGE SCAN ($($view.RangeFilter): $($subset.Count))")
        foreach ($r in $subset) {
            $lat = if ($r.IsOnline -and $r.LatencyMs -ge 0) { "$($r.LatencyMs)ms" } else { "-" }
            [void]$lines.Add("$($r.Ip) | $($r.Status) | $lat | $($r.Hostname)")
        }
        if (Set-ClipboardSingleSpaced $lines) {
            [SDTool.ClipboardHistory]::Add("Range", ($lines -join "`r`n"), $lines.ToArray(), $true)
            $view.LblStatus.Text = "Copied $($subset.Count) $($view.RangeFilter) host(s)!"
        }
    }.GetNewClosure())

    $lvRange.Add_DoubleClick({
        if ($view.LvRange.SelectedItems.Count -eq 0) { return }
        $r = $view.LvRange.SelectedItems[0].Tag
        if ($r) {
            $lat = if ($r.IsOnline -and $r.LatencyMs -ge 0) { "$($r.LatencyMs)ms" } else { "-" }
            $txt = "$($r.Ip) | $($r.Status) | $lat | $($r.Hostname)"
            if (Set-SafeClipboardText $txt) {
                [SDTool.ClipboardHistory]::Add("Range", $txt, $null, $false)
                $view.LblStatus.Text = "Copied $($r.Ip)!"
            }
        }
    }.GetNewClosure())

    $startOrStopPing = {
        if ($view.IsRunning) {
            & $cancelActivePing
            if ($view.Mode -eq "Range") {
                $view.RangeResults = @($view.Scanner.GetSnapshot())
                & $refreshRangeTable
                $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(250, 204, 21)
                $view.LblStatus.Text = "Range scan stopped"
            } else {
                & $appendConsole "`r`n[Cancelled by user]"
                $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(250, 204, 21)
                $view.LblStatus.Text = "Ping cancelled"
            }
            return
        }

        if ($view.Mode -eq "Range") {
            $vals = @()
            foreach ($bx in $view.OctetBoxes) {
                $n = 0
                if (-not [int]::TryParse($bx.Text.Trim(), [ref]$n) -or $n -lt 0 -or $n -gt 255) {
                    $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(248, 113, 113)
                    $view.LblStatus.Text = "Each octet must be 0..255"
                    return
                }
                $vals += $n
            }
            if ($vals[3] -gt $vals[4]) {
                $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(248, 113, 113)
                $view.LblStatus.Text = "Start octet ($($vals[3])) must be <= End ($($vals[4]))"
                return
            }

            $view.IsCancelled = $false
            $view.IsRunning = $true
            $view.RangeResults = @()
            & $refreshRangeTable
            $view.BtnStart.Text = "STOP SCAN"
            $view.Timer.Stop()
            $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
            $view.LblStatus.Text = "Scanning $($vals[0]).$($vals[1]).$($vals[2]).$($vals[3])-$($vals[4])..."
            $view.Scanner.StartScan($vals[0], $vals[1], $vals[2], $vals[3], $vals[4])
            $view.RangePollTimer.Start()
            return
        }

        $wan = $view.TxtWan.Text.Trim()
        $lan = $view.TxtLan.Text.Trim()
        $gw  = $view.TxtGw.Text.Trim()

        if (-not $wan -and -not $lan -and -not $gw) {
            $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(248, 113, 113)
            $view.LblStatus.Text = "Please enter at least 1 IP or host"
            return
        }

        $candidates = @(
            @{ Label = "WAN";     Value = $wan; Header = "--- 1. Pinging WAN IP: $wan ---" },
            @{ Label = "LAN";     Value = $lan; Header = "--- 2. Pinging LAN IP: $lan ---" },
            @{ Label = "Gateway"; Value = $gw;  Header = "--- 3. Pinging Gateway IP: $gw ---" }
        )

        $hdrs = [System.Collections.Generic.List[string]]::new()
        $targs = [System.Collections.Generic.List[string]]::new()
        foreach ($c in $candidates) {
            if ($c.Value) {
                if (-not (Test-ValidNetworkTarget -Target $c.Value)) {
                    $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(248, 113, 113)
                    $view.LblStatus.Text = "Invalid $($c.Label) IP/hostname"
                    Write-CompanionLog -Level "WARN" -Message "Rejected invalid ping target for $($c.Label): $($c.Value)"
                    return
                }
                [void]$hdrs.Add($c.Header)
                [void]$targs.Add($c.Value)
            }
        }

        $view.IsCancelled = $false
        $view.IsRunning = $true
        $view.BtnStart.Text = "STOP PING"
        $view.Timer.Stop()
        $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
        $view.LblStatus.Text = "Running parallel ping tests..."
        $view.TxtConsole.Clear()
        $view.ReportLines.Clear()
        $view.TxtConsole.AppendText("OUTAGE PING RESULTS (KB0019925)`r`n")
        $view.OutagePinger.Start($hdrs.ToArray(), $targs.ToArray())
        $view.OutagePollTimer.Start()
    }.GetNewClosure()

    foreach ($tb in @($txtWan, $txtLan, $txtGw) + $view.OctetBoxes) {
        $tb.Add_TextChanged({ $view.Timer.Stop() }.GetNewClosure())
        $tb.Add_KeyDown({
            param($s, $e)
            if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
                $e.SuppressKeyPress = $true
                & $startOrStopPing
            }
        }.GetNewClosure())
    }

    $btnStart.Add_Click($startOrStopPing)

    $pingTimer.Add_Tick({
        $view.Timer.Stop()
        if (Get-IsTestMode) { return }
        & $cancelActivePing
        $view.Form.Visible = $false
        Trim-ProcessMemory
    }.GetNewClosure())

    $btnReturn.Add_Click({
        $view.Timer.Stop()
        & $cancelActivePing
        $view.Form.Visible = $false
        & $OnReturn
    }.GetNewClosure())

    $btnExit.Add_Click({
        $view.Timer.Stop()
        & $cancelActivePing
        & $OnExit
    }.GetNewClosure())

    $pingForm.KeyPreview = $true
    $pingForm.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
            $view.Timer.Stop()
            & $cancelActivePing
            $view.Form.Visible = $false
            & $OnReturn
        }
    }.GetNewClosure())

    $view.Cancel = $cancelActivePing
    $view.IsActiveRunning = { return [bool]$view.IsRunning }.GetNewClosure()
    $view.SyncTabColors = $syncTabColors
    $script:PingView = $view
    return $view
}
