# ==============================================================================
# Module: ui/MainForm.ps1
# Purpose: Compact 2-column launcher dock, US timezone clocks, and quick tools
# ==============================================================================

$form = New-Object System.Windows.Forms.Form
$form.Text = "SD Companion"
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$form.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$form.TopMost = $true
$form.ShowInTaskbar = $false
$form.AutoSize = $true
$form.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$form.Padding = New-Object System.Windows.Forms.Padding(4)
Enable-DoubleBuffering $form

$mainLayout = New-Object System.Windows.Forms.FlowLayoutPanel
$mainLayout.FlowDirection = [System.Windows.Forms.FlowDirection]::LeftToRight
$mainLayout.AutoSize = $true
$mainLayout.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$mainLayout.WrapContents = $false
Enable-DoubleBuffering $mainLayout
$form.Controls.Add($mainLayout)

# Left Column (Templates T1-T8 + EDIT + Exit)
$colLeft = New-Object System.Windows.Forms.FlowLayoutPanel
$colLeft.FlowDirection = [System.Windows.Forms.FlowDirection]::TopDown
$colLeft.AutoSize = $true
$colLeft.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$colLeft.WrapContents = $false
$colLeft.Margin = New-Object System.Windows.Forms.Padding(0)
Enable-DoubleBuffering $colLeft
$mainLayout.Controls.Add($colLeft)

# Right Column (US ZONES + OUTAGE + PING + XFER + KB + DRIVE + PASS)
$colRight = New-Object System.Windows.Forms.FlowLayoutPanel
$colRight.FlowDirection = [System.Windows.Forms.FlowDirection]::TopDown
$colRight.AutoSize = $true
$colRight.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$colRight.WrapContents = $false
$colRight.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
$colRight.Padding = New-Object System.Windows.Forms.Padding(3)
$colRight.Margin = New-Object System.Windows.Forms.Padding(4, 0, 0, 0)
Enable-DoubleBuffering $colRight
$mainLayout.Controls.Add($colRight)

$toolTip = New-Object System.Windows.Forms.ToolTip
$toolTip.AutoPopDelay = 7000
$toolTip.InitialDelay = 150

# --- THEME CONTEXT MENU & SHORTCUT (10 CURATED SKINS) ---
$themeContextMenu = New-Object System.Windows.Forms.ContextMenuStrip

function Build-ThemeMenu {
    $themeContextMenu.Items.Clear()
    $hdr = $themeContextMenu.Items.Add("Visual Skins (10 Available)")
    $hdr.Enabled = $false
    $themeContextMenu.Items.Add("-")

    foreach ($tKey in $global:ThemeOrder) {
        if ($global:Themes.ContainsKey($tKey)) {
            $tObj = $global:Themes[$tKey]
            $item = $themeContextMenu.Items.Add($tObj.Name)
            $item.Tag = $tKey
            if ($tKey -eq $global:CurrentTheme) {
                $item.Checked = $true
            }
            $item.Add_Click({
                param($s, $e)
                Apply-Theme $s.Tag
                Build-ThemeMenu
            })
        }
    }
}
Build-ThemeMenu

$form.ContextMenuStrip = $themeContextMenu
$colLeft.ContextMenuStrip = $themeContextMenu
$colRight.ContextMenuStrip = $themeContextMenu

# 10s Inactivity Timer for Main Dock
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 10000
$timer.Add_Tick({
    $timer.Stop()
    $form.Visible = $false
    Trim-ProcessMemory
})

# Template Buttons T1 to T8
$btnTemplateList = @{}
for ($i = 1; $i -le 8; $i++) {
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = "T$i"
    $btn.Width = 65
    $btn.Height = 28
    $btn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $btn.FlatAppearance.BorderSize = 0
    $btn.BackColor = [System.Drawing.Color]::FromArgb(51, 65, 85)
    $btn.ForeColor = [System.Drawing.Color]::White
    $btn.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $btn.Cursor = [System.Windows.Forms.Cursors]::Hand
    $btn.Margin = New-Object System.Windows.Forms.Padding(1, 2, 1, 2)

    $btn.Add_Click({
        param($sender, $e)
        if ($sender.Tag) {
            Set-ClipboardSingleSpaced $sender.Tag
        }
        $timer.Stop()
        $timer.Start()
    })

    $colLeft.Controls.Add($btn)
    $btnTemplateList[$i] = $btn
}

# EDIT Button
$btnEdit = New-Object System.Windows.Forms.Button
$btnEdit.Text = "EDIT"
$btnEdit.Width = 65
$btnEdit.Height = 24
$btnEdit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnEdit.FlatAppearance.BorderSize = 0
$btnEdit.BackColor = [System.Drawing.Color]::FromArgb(217, 119, 6)
$btnEdit.ForeColor = [System.Drawing.Color]::White
$btnEdit.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnEdit.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnEdit.Margin = New-Object System.Windows.Forms.Padding(1, 4, 1, 2)
$toolTip.SetToolTip($btnEdit, "Open templates file to edit")

$btnEdit.Add_Click({
    $timer.Stop()
    $form.Visible = $false
    if (-not (Test-Path $global:templateFile)) {
        [System.IO.File]::WriteAllText($global:templateFile, "[01] Template Title`r`nType your template here...", [System.Text.Encoding]::UTF8)
    }
    [System.Diagnostics.Process]::Start("notepad.exe", $global:templateFile)
    Trim-ProcessMemory
})
$colLeft.Controls.Add($btnEdit)

# Exit Button
$btnExit = New-Object System.Windows.Forms.Button
$btnExit.Text = "X Exit"
$btnExit.Width = 65
$btnExit.Height = 22
$btnExit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnExit.FlatAppearance.BorderSize = 0
$btnExit.BackColor = [System.Drawing.Color]::FromArgb(185, 28, 28)
$btnExit.ForeColor = [System.Drawing.Color]::White
$btnExit.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnExit.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnExit.Margin = New-Object System.Windows.Forms.Padding(1, 2, 1, 1)
$toolTip.SetToolTip($btnExit, "Completely exit the program")
$colLeft.Controls.Add($btnExit)

# --- RIGHT COLUMN: US ZONES & SPECIAL TOOLS ---
$lblTzHeader = New-Object System.Windows.Forms.Label
$lblTzHeader.Text = "US ZONES"
$lblTzHeader.Font = New-Object System.Drawing.Font("Segoe UI", 7, [System.Drawing.FontStyle]::Bold)
$lblTzHeader.ForeColor = [System.Drawing.Color]::FromArgb(148, 163, 184)
$lblTzHeader.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$lblTzHeader.Size = New-Object System.Drawing.Size(74, 16)
$lblTzHeader.ContextMenuStrip = $themeContextMenu
$lblTzHeader.Cursor = [System.Windows.Forms.Cursors]::Hand
$lblTzHeader.Add_DoubleClick({ Cycle-NextTheme; Build-ThemeMenu })
$toolTip.SetToolTip($lblTzHeader, "US Timezones`nDouble-click to cycle themes (10 Skins)`nRight-click to select a specific skin")
$colRight.Controls.Add($lblTzHeader)

$tzInfoList = @(
    @{ Code = "ET"; Id = "Eastern Standard Time";  Desc = "Eastern Time (New York / FL / Malvern)" },
    @{ Code = "CT"; Id = "Central Standard Time";  Desc = "Central Time (Chicago / Texas)" },
    @{ Code = "MT"; Id = "Mountain Standard Time"; Desc = "Mountain Time (Denver)" },
    @{ Code = "PT"; Id = "Pacific Standard Time";  Desc = "Pacific Time (Los Angeles / WA)" }
)

$tzButtons = @{}
foreach ($tz in $tzInfoList) {
    $btnTz = New-Object System.Windows.Forms.Button
    $btnTz.Text = "$($tz.Code): --:--"
    $btnTz.Width = 74
    $btnTz.Height = 26
    $btnTz.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $btnTz.FlatAppearance.BorderSize = 0
    $btnTz.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
    $btnTz.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
    $btnTz.Font = New-Object System.Drawing.Font("Consolas", 7.5, [System.Drawing.FontStyle]::Bold)
    $btnTz.Cursor = [System.Windows.Forms.Cursors]::Hand
    $btnTz.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
    $btnTz.Tag = $tz
    $toolTip.SetToolTip($btnTz, "$($tz.Desc)`nClick to copy time and zone")

    $btnTz.Add_Click({
        param($sender, $e)
        $tzData = $sender.Tag
        $nowUtc = [System.DateTime]::UtcNow
        $tZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($tzData.Id)
        $localTime = [System.TimeZoneInfo]::ConvertTimeFromUtc($nowUtc, $tZone)
        $timeStr = $localTime.ToString("HH:mm") + " " + $tzData.Code
        Set-SafeClipboardText $timeStr
        $timer.Stop()
        $timer.Start()
    })

    $colRight.Controls.Add($btnTz)
    $tzButtons[$tz.Code] = $btnTz
}

# OUTAGE Button (KB0012694)
$btnOutage = New-Object System.Windows.Forms.Button
$btnOutage.Text = "OUTAGE"
$btnOutage.Width = 74
$btnOutage.Height = 28
$btnOutage.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnOutage.FlatAppearance.BorderSize = 0
$btnOutage.BackColor = [System.Drawing.Color]::FromArgb(234, 179, 8)
$btnOutage.ForeColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
$btnOutage.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnOutage.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnOutage.Margin = New-Object System.Windows.Forms.Padding(0, 6, 0, 2)
$toolTip.SetToolTip($btnOutage, "Outage Diagnostic Template (KB0012694)")

$btnOutage.Add_Click({
    param($sender, $e)
    if ($sender.Tag) {
        Set-ClipboardSingleSpaced $sender.Tag
    }
    $timer.Stop()
    $timer.Start()
})
$colRight.Controls.Add($btnOutage)

# PING Button (KB0019925)
$btnPing = New-Object System.Windows.Forms.Button
$btnPing.Text = "PING"
$btnPing.Width = 74
$btnPing.Height = 28
$btnPing.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnPing.FlatAppearance.BorderSize = 0
$btnPing.BackColor = [System.Drawing.Color]::FromArgb(14, 116, 144)
$btnPing.ForeColor = [System.Drawing.Color]::White
$btnPing.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnPing.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnPing.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
$toolTip.SetToolTip($btnPing, "Network Diagnostics (WAN, LAN, Gateway)")
$colRight.Controls.Add($btnPing)

# XFER Button (KB0015053)
$btnXfer = New-Object System.Windows.Forms.Button
$btnXfer.Text = "XFER"
$btnXfer.Width = 74
$btnXfer.Height = 28
$btnXfer.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnXfer.FlatAppearance.BorderSize = 0
$btnXfer.BackColor = [System.Drawing.Color]::FromArgb(124, 58, 237)
$btnXfer.ForeColor = [System.Drawing.Color]::White
$btnXfer.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnXfer.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnXfer.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
$toolTip.SetToolTip($btnXfer, "Transfer Directory (KB0015053)")
$colRight.Controls.Add($btnXfer)

# KB Button
$btnKb = New-Object System.Windows.Forms.Button
$btnKb.Text = "KB"
$btnKb.Width = 74
$btnKb.Height = 28
$btnKb.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnKb.FlatAppearance.BorderSize = 0
$btnKb.BackColor = [System.Drawing.Color]::FromArgb(5, 150, 105)
$btnKb.ForeColor = [System.Drawing.Color]::White
$btnKb.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnKb.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnKb.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
$toolTip.SetToolTip($btnKb, "Top Knowledge Base Articles Quick Lookup")
$colRight.Controls.Add($btnKb)

# DRIVE Button (KB0042666)
$btnDrive = New-Object System.Windows.Forms.Button
$btnDrive.Text = "DRIVE"
$btnDrive.Width = 74
$btnDrive.Height = 28
$btnDrive.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnDrive.FlatAppearance.BorderSize = 0
$btnDrive.BackColor = [System.Drawing.Color]::FromArgb(2, 132, 199)
$btnDrive.ForeColor = [System.Drawing.Color]::White
$btnDrive.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnDrive.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnDrive.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
$toolTip.SetToolTip($btnDrive, "Network Drive Mapping Paths (KB0042666)")
$colRight.Controls.Add($btnDrive)

# PASS Button (CSPRNG Password Generator)
$btnPwd = New-Object System.Windows.Forms.Button
$btnPwd.Text = "PASS"
$btnPwd.Width = 74
$btnPwd.Height = 28
$btnPwd.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnPwd.FlatAppearance.BorderSize = 0
$btnPwd.BackColor = [System.Drawing.Color]::FromArgb(219, 39, 119)
$btnPwd.ForeColor = [System.Drawing.Color]::White
$btnPwd.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnPwd.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnPwd.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
$toolTip.SetToolTip($btnPwd, "Secure Password Generator (CSPRNG 11-30 chars + ICAO/NATO)")
$colRight.Controls.Add($btnPwd)

function Refresh-TemplateButtons {
    for ($i = 1; $i -le 8; $i++) {
        $btn = $btnTemplateList[$i]
        if ($global:Templates.ContainsKey($i)) {
            $item = $global:Templates[$i]
            $btn.Tag = $item.Lines
            $btn.Visible = $true
            $toolTip.SetToolTip($btn, "[$($item.Header)]`n`n$($item.Body)")
        } else {
            $btn.Tag = $null
            $btn.Visible = $false
        }
    }

    if ($global:OutageTemplate) {
        $btnOutage.Tag = $global:OutageTemplate.Lines
        $toolTip.SetToolTip($btnOutage, "[$($global:OutageTemplate.Header)]`n`n$($global:OutageTemplate.Body)")
        $btnOutage.Visible = $true
    } else {
        $btnOutage.Visible = $false
    }
}

function Update-Timezones {
    $nowUtc = [System.DateTime]::UtcNow
    foreach ($tz in $tzInfoList) {
        try {
            $tZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($tz.Id)
            $localTime = [System.TimeZoneInfo]::ConvertTimeFromUtc($nowUtc, $tZone)
            $tzButtons[$tz.Code].Text = "$($tz.Code): " + $localTime.ToString("HH:mm")
        } catch { }
    }
}

$form.Add_Deactivate({
    $subFormVisible = ($pingForm -and $pingForm.Visible) -or `
                      ($xferForm -and $xferForm.Visible) -or `
                      ($kbForm -and $kbForm.Visible) -or `
                      ($driveForm -and $driveForm.Visible) -or `
                      ($pwdForm -and $pwdForm.Visible)
    if (-not $subFormVisible) {
        $timer.Stop()
        $form.Visible = $false
        Trim-ProcessMemory
    }
})

$form.KeyPreview = $true
$form.Add_KeyDown({
    param($s, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
        $timer.Stop()
        $form.Visible = $false
        Trim-ProcessMemory
    }
})
