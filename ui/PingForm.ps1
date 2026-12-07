# ==============================================================================
# Module: ui/PingForm.ps1
# Purpose: Network Diagnostics Ping Tool (WAN, LAN, Gateway) with movable window
# ==============================================================================

$pingForm = New-Object System.Windows.Forms.Form
$pingForm.Text = "Outage Diagnostics"
$pingForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$pingForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$pingForm.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
$pingForm.TopMost = $true
$pingForm.ShowInTaskbar = $false
$pingForm.Size = New-Object System.Drawing.Size(320, 390)
$pingForm.Padding = New-Object System.Windows.Forms.Padding(8)
Enable-DoubleBuffering $pingForm

# Draggable Title Header
$pHeader = New-Object System.Windows.Forms.Label
$pHeader.Text = "PING DIAGNOSTICS (KB0019925)"
$pHeader.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$pHeader.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
$pHeader.Dock = [System.Windows.Forms.DockStyle]::Top
$pHeader.Height = 22
$pingForm.Controls.Add($pHeader)

# Enable dragging from header and form background
Enable-FormDrag $pingForm $pHeader
Enable-FormDrag $pingForm $pingForm

# 1. WAN
$lblWan = New-Object System.Windows.Forms.Label
$lblWan.Text = "1. WAN (Public IP):"
$lblWan.ForeColor = [System.Drawing.Color]::FromArgb(226, 232, 240)
$lblWan.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$lblWan.Location = New-Object System.Drawing.Point(10, 30)
$lblWan.Size = New-Object System.Drawing.Size(120, 16)
$pingForm.Controls.Add($lblWan)

$txtWan = New-Object System.Windows.Forms.TextBox
$txtWan.Location = New-Object System.Drawing.Point(135, 28)
$txtWan.Width = 175
$txtWan.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$txtWan.ForeColor = [System.Drawing.Color]::White
$txtWan.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtWan.Font = New-Object System.Drawing.Font("Consolas", 8.5)
$pingForm.Controls.Add($txtWan)

# 2. LAN
$lblLan = New-Object System.Windows.Forms.Label
$lblLan.Text = "2. LAN (Rivermine IP):"
$lblLan.ForeColor = [System.Drawing.Color]::FromArgb(226, 232, 240)
$lblLan.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$lblLan.Location = New-Object System.Drawing.Point(10, 56)
$lblLan.Size = New-Object System.Drawing.Size(120, 16)
$pingForm.Controls.Add($lblLan)

$txtLan = New-Object System.Windows.Forms.TextBox
$txtLan.Location = New-Object System.Drawing.Point(135, 54)
$txtLan.Width = 175
$txtLan.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$txtLan.ForeColor = [System.Drawing.Color]::White
$txtLan.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtLan.Font = New-Object System.Drawing.Font("Consolas", 8.5)
$pingForm.Controls.Add($txtLan)

# 3. Gateway
$lblGw = New-Object System.Windows.Forms.Label
$lblGw.Text = "3. Gateway IP:"
$lblGw.ForeColor = [System.Drawing.Color]::FromArgb(226, 232, 240)
$lblGw.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$lblGw.Location = New-Object System.Drawing.Point(10, 82)
$lblGw.Size = New-Object System.Drawing.Size(120, 16)
$pingForm.Controls.Add($lblGw)

$txtGw = New-Object System.Windows.Forms.TextBox
$txtGw.Location = New-Object System.Drawing.Point(135, 80)
$txtGw.Width = 175
$txtGw.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$txtGw.ForeColor = [System.Drawing.Color]::White
$txtGw.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtGw.Font = New-Object System.Drawing.Font("Consolas", 8.5)
$pingForm.Controls.Add($txtGw)

# Ensure typing stops any pending timer
$txtWan.Add_TextChanged({ $pingTimer.Stop() })
$txtLan.Add_TextChanged({ $pingTimer.Stop() })
$txtGw.Add_TextChanged({ $pingTimer.Stop() })

# Console Output
$txtConsole = New-Object System.Windows.Forms.TextBox
$txtConsole.Location = New-Object System.Drawing.Point(10, 110)
$txtConsole.Size = New-Object System.Drawing.Size(300, 155)
$txtConsole.Multiline = $true
$txtConsole.ReadOnly = $true
$txtConsole.ScrollBars = [System.Windows.Forms.ScrollBars]::Vertical
$txtConsole.BackColor = [System.Drawing.Color]::FromArgb(2, 6, 23)
$txtConsole.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
$txtConsole.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtConsole.Font = New-Object System.Drawing.Font("Consolas", 7.5)
$pingForm.Controls.Add($txtConsole)

# Buttons
$btnStart = New-Object System.Windows.Forms.Button
$btnStart.Text = "START PING"
$btnStart.Location = New-Object System.Drawing.Point(10, 275)
$btnStart.Size = New-Object System.Drawing.Size(130, 28)
$btnStart.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnStart.FlatAppearance.BorderSize = 0
$btnStart.BackColor = [System.Drawing.Color]::FromArgb(2, 132, 199)
$btnStart.ForeColor = [System.Drawing.Color]::White
$btnStart.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$btnStart.Cursor = [System.Windows.Forms.Cursors]::Hand
$pingForm.Controls.Add($btnStart)

$btnReturn = New-Object System.Windows.Forms.Button
$btnReturn.Text = "< Return"
$btnReturn.Location = New-Object System.Drawing.Point(150, 275)
$btnReturn.Size = New-Object System.Drawing.Size(75, 28)
$btnReturn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnReturn.FlatAppearance.BorderSize = 0
$btnReturn.BackColor = [System.Drawing.Color]::FromArgb(71, 85, 105)
$btnReturn.ForeColor = [System.Drawing.Color]::White
$btnReturn.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$btnReturn.Cursor = [System.Windows.Forms.Cursors]::Hand
$pingForm.Controls.Add($btnReturn)

$btnPingExit = New-Object System.Windows.Forms.Button
$btnPingExit.Text = "X Exit"
$btnPingExit.Location = New-Object System.Drawing.Point(235, 275)
$btnPingExit.Size = New-Object System.Drawing.Size(75, 28)
$btnPingExit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnPingExit.FlatAppearance.BorderSize = 0
$btnPingExit.BackColor = [System.Drawing.Color]::FromArgb(185, 28, 28)
$btnPingExit.ForeColor = [System.Drawing.Color]::White
$btnPingExit.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnPingExit.Cursor = [System.Windows.Forms.Cursors]::Hand
$pingForm.Controls.Add($btnPingExit)

# Status Label
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = ""
$lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
$lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblStatus.Location = New-Object System.Drawing.Point(10, 312)
$lblStatus.Size = New-Object System.Drawing.Size(300, 35)
$lblStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$pingForm.Controls.Add($lblStatus)

$pingTimer = New-Object System.Windows.Forms.Timer
$pingTimer.Interval = 10000
$pingTimer.Add_Tick({
    $pingTimer.Stop()
    $pingForm.Visible = $false
    Trim-ProcessMemory
})

function Stream-LivePing($ip, $headerText, $consoleBox, $reportList) {
    if (-not $ip) { return }
    $consoleBox.AppendText("`r`n" + $headerText + "`r`n")
    $consoleBox.ScrollToCaret()
    [System.Windows.Forms.Application]::DoEvents()
    [void]$reportList.Add($headerText)

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "ping.exe"
    $psi.Arguments = "-n 4 $ip"
    $psi.RedirectStandardOutput = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true

    $proc = [System.Diagnostics.Process]::Start($psi)
    while (-not $proc.StandardOutput.EndOfStream) {
        $line = $proc.StandardOutput.ReadLine()
        if ($line -and $line.Trim().Length -gt 0) {
            $trimmed = $line.Trim()
            $consoleBox.AppendText($trimmed + "`r`n")
            $consoleBox.ScrollToCaret()
            [System.Windows.Forms.Application]::DoEvents()
            [void]$reportList.Add($trimmed)
        }
    }
    $proc.WaitForExit()
}

$btnStart.Add_Click({
    $wan = $txtWan.Text.Trim()
    $lan = $txtLan.Text.Trim()
    $gw  = $txtGw.Text.Trim()

    if (-not $wan -and -not $lan -and -not $gw) {
        $lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(248, 113, 113)
        $lblStatus.Text = "Please enter at least 1 IP address"
        return
    }

    $btnStart.Enabled = $false
    $lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
    $lblStatus.Text = "Running live ping tests..."
    $txtConsole.Clear()
    $txtConsole.AppendText("OUTAGE PING RESULTS (KB0019925)`r`n")
    $pingForm.Refresh()

    $report = New-Object System.Collections.ArrayList
    [void]$report.Add("OUTAGE PING RESULTS (KB0019925)")

    if ($wan) { Stream-LivePing $wan "--- 1. Pinging WAN IP: $wan ---" $txtConsole $report }
    if ($lan) { Stream-LivePing $lan "--- 2. Pinging LAN IP: $lan ---" $txtConsole $report }
    if ($gw)  { Stream-LivePing $gw  "--- 3. Pinging Gateway IP: $gw ---" $txtConsole $report }

    $txtConsole.AppendText("`r`nTests completed.`r`n")
    $txtConsole.ScrollToCaret()
    [void]$report.Add("Tests completed.")

    Set-ClipboardSingleSpaced $report
    $lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
    $lblStatus.Text = "Copied to clipboard!"
    $btnStart.Enabled = $true
    $pingTimer.Stop()
})

$btnReturn.Add_Click({
    $pingTimer.Stop()
    $pingForm.Visible = $false
    $form.Visible = $true
    $form.Activate()
    $timer.Stop()
    $timer.Start()
})

$pingForm.KeyPreview = $true
$pingForm.Add_KeyDown({
    param($s, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
        $pingTimer.Stop()
        $pingForm.Visible = $false
        Trim-ProcessMemory
    }
})
