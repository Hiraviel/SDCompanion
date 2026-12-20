# ==============================================================================
# Module: ui/MainForm.ps1
# Purpose: Symmetric 2x2 dock, short labels, 1..0 hotkeys, auto-hide & history
# ==============================================================================

function New-MainView {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][scriptblock]$OnExit,
        [Parameter(Mandatory = $true)][scriptblock]$OnOpenPing,
        [Parameter(Mandatory = $true)][scriptblock]$OnOpenXfer,
        [Parameter(Mandatory = $true)][scriptblock]$OnOpenKb,
        [Parameter(Mandatory = $true)][scriptblock]$OnOpenDrive,
        [Parameter(Mandatory = $true)][scriptblock]$OnOpenPwd,
        [Parameter(Mandatory = $true)][scriptblock]$OnOpenCmd,
        [Parameter(Mandatory = $true)][scriptblock]$OnOpenLinks,
        [Parameter(Mandatory = $true)][scriptblock]$OnTimer,
        [Parameter(Mandatory = $true)][scriptblock]$IsSubFormVisible,
        [scriptblock]$IsTimerRunning = $null,
        [scriptblock]$IsPingRunning  = $null
    )

    $themeOrder = $script:ThemeOrder
    $themes     = $script:Themes
    $cacheState = $script:CacheState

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

    $mainLayout = New-Object System.Windows.Forms.TableLayoutPanel
    $mainLayout.ColumnCount = 2
    $mainLayout.RowCount = 3
    $mainLayout.AutoSize = $true
    $mainLayout.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
    $mainLayout.Margin = New-Object System.Windows.Forms.Padding(0)
    $mainLayout.Padding = New-Object System.Windows.Forms.Padding(0)
    [void]$mainLayout.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::AutoSize)))
    [void]$mainLayout.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::AutoSize)))
    [void]$mainLayout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::AutoSize)))
    [void]$mainLayout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::AutoSize)))
    [void]$mainLayout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::AutoSize)))
    Enable-DoubleBuffering $mainLayout
    $form.Controls.Add($mainLayout)

    $colLeft = New-Object System.Windows.Forms.FlowLayoutPanel
    $colLeft.FlowDirection = [System.Windows.Forms.FlowDirection]::TopDown
    $colLeft.AutoSize = $true
    $colLeft.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
    $colLeft.WrapContents = $false
    $colLeft.Dock = [System.Windows.Forms.DockStyle]::Fill
    $colLeft.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
    $colLeft.Padding = New-Object System.Windows.Forms.Padding(4)
    $colLeft.Margin = New-Object System.Windows.Forms.Padding(0, 0, 2, 0)
    Enable-DoubleBuffering $colLeft
    $mainLayout.Controls.Add($colLeft, 0, 0)

    $colRight = New-Object System.Windows.Forms.FlowLayoutPanel
    $colRight.FlowDirection = [System.Windows.Forms.FlowDirection]::TopDown
    $colRight.AutoSize = $true
    $colRight.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
    $colRight.WrapContents = $false
    $colRight.Dock = [System.Windows.Forms.DockStyle]::Fill
    $colRight.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
    $colRight.Padding = New-Object System.Windows.Forms.Padding(4)
    $colRight.Margin = New-Object System.Windows.Forms.Padding(2, 0, 0, 0)
    Enable-DoubleBuffering $colRight
    $mainLayout.Controls.Add($colRight, 1, 0)

    $toolTip = New-Object System.Windows.Forms.ToolTip
    $toolTip.AutoPopDelay = 7000
    $toolTip.InitialDelay = 150

    $themeContextMenu = New-Object System.Windows.Forms.ContextMenuStrip
    $historyMenu = New-Object System.Windows.Forms.ContextMenuStrip

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 10000

    $clockTimer = New-Object System.Windows.Forms.Timer
    $clockTimer.Interval = 15000

    # Quick auto-hide timer after copying (280ms so user sees "Copied!" flash)
    $autoHideTimer = New-Object System.Windows.Forms.Timer
    $autoHideTimer.Interval = 280

    $tzHeaderRef = @{ Label = $null }
    $onToggleTestMode = {
        param($s, $e)
        $next = -not (Get-IsTestMode)
        Set-TestMode $next
        $s.Checked = $next
        if ($tzHeaderRef.Label) {
            $tzHeaderRef.Label.Text = if ($next) { "TEST MODE" } else { "US ZONES" }
        }
        if ($next) {
            $timer.Stop()
            $autoHideTimer.Stop()
        } elseif ($form.Visible) {
            $timer.Stop()
            $timer.Start()
        }
    }.GetNewClosure()

    $buildThemeMenu = $null
    $buildThemeMenu = {
        $themeContextMenu.Items.Clear()
        $hdr = $themeContextMenu.Items.Add("Visual Skins (10 Available)")
        $hdr.Enabled = $false
        [void]$themeContextMenu.Items.Add("-")

        foreach ($tKey in $themeOrder) {
            if ($themes.ContainsKey($tKey)) {
                $tObj = $themes[$tKey]
                $item = $themeContextMenu.Items.Add($tObj.Name)
                $item.Tag = $tKey
                if ($tKey -eq (Get-CurrentTheme)) { $item.Checked = $true }
                $item.Add_Click({
                    param($s, $e)
                    Apply-Theme $s.Tag
                })
            }
        }

        [void]$themeContextMenu.Items.Add("-")
        $testItem = $themeContextMenu.Items.Add("Test Mode (No Auto-Hide)")
        $testItem.Checked = (Get-IsTestMode)
        $testItem.Add_Click($onToggleTestMode)
    }.GetNewClosure()
    & $buildThemeMenu

    $form.ContextMenuStrip = $themeContextMenu
    $colLeft.ContextMenuStrip = $themeContextMenu
    $colRight.ContextMenuStrip = $themeContextMenu


    $flashTimer = New-Object System.Windows.Forms.Timer
    $flashTimer.Interval = 850
    $flashState = @{ Button = $null; OrigText = "" }
    $flashTimer.Add_Tick({
        $flashTimer.Stop()
        if ($flashState.Button -and -not $flashState.Button.IsDisposed) {
            $flashState.Button.Text = $flashState.OrigText
        }
        $flashState.Button = $null
    }.GetNewClosure())

    $autoHideTimer.Add_Tick({
        $autoHideTimer.Stop()
        if (Get-IsTestMode) {
            $flashTimer.Stop()
            if ($flashState.Button -and -not $flashState.Button.IsDisposed) {
                $flashState.Button.Text = $flashState.OrigText
            }
            $flashState.Button = $null
            return
        }
        $timer.Stop()
        $clockTimer.Stop()
        $flashTimer.Stop()
        if ($flashState.Button -and -not $flashState.Button.IsDisposed) {
            $flashState.Button.Text = $flashState.OrigText
        }
        $flashState.Button = $null
        $form.Visible = $false
        Trim-ProcessMemory
    }.GetNewClosure())

    $flashAndAutoHide = {
        param($btn)
        if ($flashState.Button -and -not $flashState.Button.IsDisposed) {
            $flashState.Button.Text = $flashState.OrigText
        }
        $flashState.Button = $btn
        $flashState.OrigText = $btn.Text
        $btn.Text = "Copied!"
        $flashTimer.Stop()
        $flashTimer.Start()
        $autoHideTimer.Stop()
        $autoHideTimer.Start()
    }.GetNewClosure()

    $btnFontBold = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
    $btnFontMed  = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
    $btnFontSm   = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)

    $btnTemplateList = @{}
    foreach ($i in 1..10) {
        $btn = New-FlatButton -Text "T$i" -Width 74 -Height 27 -Font $btnFontBold
        $btn.Margin = New-Object System.Windows.Forms.Padding(0, 1, 0, 2)
        $btn.Add_Click({
            param($sender, $e)
            if ($sender.Tag) {
                if (Set-ClipboardSingleSpaced $sender.Tag) {
                    $joined = $sender.Tag -join "`r`n"
                    [SDTool.ClipboardHistory]::Add($sender.Text, $joined, $sender.Tag, $true)
                    & $flashAndAutoHide $sender
                }
            } else {
                $timer.Stop()
                $clockTimer.Stop()
                $form.Visible = $false
                [void](Open-SafeTextEditor -BaseDir $BaseDir -FilePath $cacheState.TemplateFile -DefaultContent "[01|Tag] Template Title`r`nType your template here...")
                Trim-ProcessMemory
            }
        }.GetNewClosure())
        $colLeft.Controls.Add($btn)
        $btnTemplateList[$i] = $btn
    }

    # Compact [-][+] template count stepper (74px total width)
    $pnlTplStep = New-Object System.Windows.Forms.FlowLayoutPanel
    $pnlTplStep.FlowDirection = [System.Windows.Forms.FlowDirection]::LeftToRight
    $pnlTplStep.AutoSize = $true
    $pnlTplStep.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
    $pnlTplStep.WrapContents = $false
    $pnlTplStep.Margin = New-Object System.Windows.Forms.Padding(0, 4, 0, 1)

    $btnTplMinus = New-FlatButton -Text "-" -Width 36 -Height 22 -Font $btnFontMed
    $btnTplMinus.Margin = New-Object System.Windows.Forms.Padding(0)
    $toolTip.SetToolTip($btnTplMinus, "Hide last template slot (min 1)")

    $btnTplPlus = New-FlatButton -Text "+" -Width 36 -Height 22 -Font $btnFontMed
    $btnTplPlus.Margin = New-Object System.Windows.Forms.Padding(2, 0, 0, 0)
    $toolTip.SetToolTip($btnTplPlus, "Show another template slot (max 10)")

    $pnlTplStep.Controls.Add($btnTplMinus)
    $pnlTplStep.Controls.Add($btnTplPlus)
    $colLeft.Controls.Add($pnlTplStep)

    # Row 1 Footer: TIMER (col 0) & HIST (col 1)
    $btnTimer = New-FlatButton -Text "TIMER" -Width 74 -Height 22 -Font $btnFontSm `
        -BackColor ([System.Drawing.Color]::FromArgb(30, 41, 59)) `
        -ForeColor ([System.Drawing.Color]::FromArgb(148, 163, 184))
    $btnTimer.Anchor = [System.Windows.Forms.AnchorStyles]::None
    $btnTimer.Margin = New-Object System.Windows.Forms.Padding(4, 5, 6, 2)
    $toolTip.SetToolTip($btnTimer, "Wait Timer & No Dead Air clock")
    $btnTimer.Add_Click({
        $timer.Stop()
        $clockTimer.Stop()
        $form.Visible = $false
        & $OnTimer
    }.GetNewClosure())
    $mainLayout.Controls.Add($btnTimer, 0, 1)

    $btnHist = New-FlatButton -Text "HIST (0)" -Width 74 -Height 22 -Font $btnFontSm `
        -BackColor ([System.Drawing.Color]::FromArgb(30, 41, 59)) `
        -ForeColor ([System.Drawing.Color]::FromArgb(148, 163, 184))
    $btnHist.Anchor = [System.Windows.Forms.AnchorStyles]::None
    $btnHist.Margin = New-Object System.Windows.Forms.Padding(6, 5, 4, 2)
    $toolTip.SetToolTip($btnHist, "Recent items copied from Companion (max 5, excludes passwords)")
    $mainLayout.Controls.Add($btnHist, 1, 1)

    # Row 2 Footer (Always bottom-most): EDIT (col 0) & X Exit (col 1)
    $btnEdit = New-FlatButton -Text "EDIT" -Width 74 -Height 24 -Font $btnFontMed
    $btnEdit.Anchor = [System.Windows.Forms.AnchorStyles]::None
    $btnEdit.Margin = New-Object System.Windows.Forms.Padding(4, 2, 6, 2)
    $toolTip.SetToolTip($btnEdit, "Open templates file to edit`nTip: Use [01|Short] Title for button labels")
    $btnEdit.Add_Click({
        $timer.Stop()
        $clockTimer.Stop()
        $form.Visible = $false
        [void](Open-SafeTextEditor -BaseDir $BaseDir -FilePath $cacheState.TemplateFile -DefaultContent "[01|Tag] Template Title`r`nType your template here...")
        Trim-ProcessMemory
    }.GetNewClosure())
    $mainLayout.Controls.Add($btnEdit, 0, 2)

    $btnExit = New-FlatButton -Text "X Exit" -Width 74 -Height 24 -Font $btnFontSm
    $btnExit.Anchor = [System.Windows.Forms.AnchorStyles]::None
    $btnExit.Margin = New-Object System.Windows.Forms.Padding(6, 2, 4, 2)
    $toolTip.SetToolTip($btnExit, "Completely exit the program")
    $btnExit.Add_Click($OnExit)
    $mainLayout.Controls.Add($btnExit, 1, 2)

    $btnHist.Add_Click({
        $timer.Stop(); $timer.Start()
        $historyMenu.Items.Clear()
        $entries = [SDTool.ClipboardHistory]::GetAll()
        if ($entries.Count -eq 0) {
            $emptyItem = $historyMenu.Items.Add("(No recent copies yet)")
            $emptyItem.Enabled = $false
        } else {
            $hdr = $historyMenu.Items.Add("Recent Copies (Click to Re-copy)")
            $hdr.Enabled = $false
            [void]$historyMenu.Items.Add("-")
            foreach ($entry in $entries) {
                $mi = $historyMenu.Items.Add("[$($entry.Label)] $($entry.Preview)")
                $mi.Tag = $entry
                $mi.Add_Click({
                    param($s, $e)
                    $ent = $s.Tag
                    $ok = if ($ent.IsHtml -and $ent.Lines) {
                        Set-ClipboardSingleSpaced $ent.Lines
                    } else {
                        Set-SafeClipboardText $ent.Text
                    }
                    if ($ok) {
                        & $flashAndAutoHide $btnHist
                    }
                }.GetNewClosure())
            }
        }
        $pt = New-Object System.Drawing.Point(0, $btnHist.Height)
        $historyMenu.Show($btnHist, $pt)
    }.GetNewClosure())

    # Right Column
    $lblTzHeader = New-Object System.Windows.Forms.Label
    $tzHeaderRef.Label = $lblTzHeader
    $lblTzHeader.Text = if (Get-IsTestMode) { "TEST MODE" } else { "US ZONES" }
    $lblTzHeader.Font = New-Object System.Drawing.Font("Segoe UI", 7, [System.Drawing.FontStyle]::Bold)
    $lblTzHeader.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $lblTzHeader.Size = New-Object System.Drawing.Size(74, 16)
    $lblTzHeader.ContextMenuStrip = $themeContextMenu
    $lblTzHeader.Cursor = [System.Windows.Forms.Cursors]::Hand
    $lblTzHeader.Add_DoubleClick({ Cycle-NextTheme })
    $toolTip.SetToolTip($lblTzHeader, "US Timezones`nDouble-click to cycle themes (10 Skins)`nRight-click to select a specific skin")
    $colRight.Controls.Add($lblTzHeader)

    $tzInfoList = @(
        @{ Code = "ET"; Id = "Eastern Standard Time";  Desc = "Eastern Time (New York / FL / Malvern)"; Zone = $null },
        @{ Code = "CT"; Id = "Central Standard Time";  Desc = "Central Time (Chicago / Texas)";         Zone = $null },
        @{ Code = "MT"; Id = "Mountain Standard Time"; Desc = "Mountain Time (Denver)";                 Zone = $null },
        @{ Code = "PT"; Id = "Pacific Standard Time";  Desc = "Pacific Time (Los Angeles / WA)";        Zone = $null }
    )
    foreach ($tz in $tzInfoList) {
        try {
            $tz.Zone = [System.TimeZoneInfo]::FindSystemTimeZoneById($tz.Id)
        } catch {
            Write-CompanionLog -Level "WARN" -Message "Failed pre-loading timezone '$($tz.Id)': $($_.Exception.Message)"
        }
    }

    $tzFont = New-Object System.Drawing.Font("Consolas", 7.5, [System.Drawing.FontStyle]::Bold)
    $tzButtons = @{}
    foreach ($tz in $tzInfoList) {
        $btnTz = New-FlatButton -Text "$($tz.Code): --:--" -Width 74 -Height 24 -Font $tzFont
        $btnTz.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
        $btnTz.Tag = $tz
        $toolTip.SetToolTip($btnTz, "$($tz.Desc)`nClick to copy time and zone")
        $btnTz.Add_Click({
            param($sender, $e)
            $tzData = $sender.Tag
            if ($tzData.Zone) {
                $localTime = [System.TimeZoneInfo]::ConvertTimeFromUtc([System.DateTime]::UtcNow, $tzData.Zone)
                $timeStr = $localTime.ToString("HH:mm") + " " + $tzData.Code
                if (Set-SafeClipboardText $timeStr) {
                    [SDTool.ClipboardHistory]::Add($tzData.Code, $timeStr, $null, $false)
                    & $flashAndAutoHide $sender
                }
            }
        }.GetNewClosure())
        $colRight.Controls.Add($btnTz)
        $tzButtons[$tz.Code] = $btnTz
    }

    $btnOutage = New-FlatButton -Text "OUTAGE" -Width 74 -Height 26 -Font $btnFontSm
    $btnOutage.Margin = New-Object System.Windows.Forms.Padding(0, 6, 0, 2)
    $toolTip.SetToolTip($btnOutage, "Outage Diagnostic Template (KB0012694)")
    $btnOutage.Add_Click({
        param($sender, $e)
        if ($sender.Tag) {
            if (Set-ClipboardSingleSpaced $sender.Tag) {
                $joined = $sender.Tag -join "`r`n"
                [SDTool.ClipboardHistory]::Add("OUTAGE", $joined, $sender.Tag, $true)
                & $flashAndAutoHide $sender
            }
        }
    }.GetNewClosure())
    $colRight.Controls.Add($btnOutage)

    $btnPing = New-FlatButton -Text "PING" -Width 74 -Height 26 -Font $btnFontMed
    $btnPing.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
    $toolTip.SetToolTip($btnPing, "Network Diagnostics (WAN, LAN, Gateway)")
    $btnPing.Add_Click($OnOpenPing)
    $colRight.Controls.Add($btnPing)

    $btnXfer = New-FlatButton -Text "XFER" -Width 74 -Height 26 -Font $btnFontMed
    $btnXfer.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
    $toolTip.SetToolTip($btnXfer, "Transfer Directory (KB0015053)")
    $btnXfer.Add_Click($OnOpenXfer)
    $colRight.Controls.Add($btnXfer)

    $btnKb = New-FlatButton -Text "KB" -Width 74 -Height 26 -Font $btnFontMed
    $btnKb.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
    $toolTip.SetToolTip($btnKb, "Top Knowledge Base Articles Quick Lookup")
    $btnKb.Add_Click($OnOpenKb)
    $colRight.Controls.Add($btnKb)

    $btnDrive = New-FlatButton -Text "DRIVE" -Width 74 -Height 26 -Font $btnFontMed
    $btnDrive.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
    $toolTip.SetToolTip($btnDrive, "Network Drive Mapping Paths (KB0042666)")
    $btnDrive.Add_Click($OnOpenDrive)
    $colRight.Controls.Add($btnDrive)

    $btnPwd = New-FlatButton -Text "PASS" -Width 74 -Height 26 -Font $btnFontMed
    $btnPwd.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
    $toolTip.SetToolTip($btnPwd, "Secure Password Generator (CSPRNG 11-30 chars + ICAO/NATO)")
    $btnPwd.Add_Click($OnOpenPwd)
    $colRight.Controls.Add($btnPwd)

    $btnCmd = New-FlatButton -Text "CMD" -Width 74 -Height 25 -Font $btnFontMed
    $btnCmd.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
    $toolTip.SetToolTip($btnCmd, "Support Commands Catalog by Problem")
    $btnCmd.Add_Click($OnOpenCmd)
    $colRight.Controls.Add($btnCmd)

    $btnLinks = New-FlatButton -Text "LINKS" -Width 74 -Height 25 -Font $btnFontMed
    $btnLinks.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)
    $toolTip.SetToolTip($btnLinks, "Quick Portals & Tools URLs")
    $btnLinks.Add_Click($OnOpenLinks)
    $colRight.Controls.Add($btnLinks)

    $updateTimezones = {
        $nowUtc = [System.DateTime]::UtcNow
        foreach ($tz in $tzInfoList) {
            if ($tz.Zone -and (-not $flashState.Button -or $flashState.Button -ne $tzButtons[$tz.Code])) {
                $localTime = [System.TimeZoneInfo]::ConvertTimeFromUtc($nowUtc, $tz.Zone)
                $tzButtons[$tz.Code].Text = "$($tz.Code): " + $localTime.ToString("HH:mm")
            }
        }
        $btnHist.Text = "HIST ($([SDTool.ClipboardHistory]::Count))"
        # Sync subtle theme colors on HIST button without modifying Theme.ps1
        $btnHist.BackColor = $colLeft.BackColor
        $btnHist.ForeColor  = $lblTzHeader.ForeColor
        $btnCmd.BackColor   = $btnPing.BackColor;  $btnCmd.ForeColor   = $btnPing.ForeColor
        $btnLinks.BackColor = $btnDrive.BackColor; $btnLinks.ForeColor = $btnDrive.ForeColor
    }.GetNewClosure()

    $clockTimer.Add_Tick({
        if ($form.Visible) { & $updateTimezones }
    }.GetNewClosure())

    $timer.Add_Tick({
        $timer.Stop()
        if (Get-IsTestMode) { return }
        $clockTimer.Stop()
        $form.Visible = $false
        Trim-ProcessMemory
    }.GetNewClosure())

    $form.Add_Deactivate({
        if (-not (Get-IsTestMode) -and -not $historyMenu.Visible -and -not (& $IsSubFormVisible)) {
            $timer.Stop()
            $clockTimer.Stop()
            $form.Visible = $false
            Trim-ProcessMemory
        }
    }.GetNewClosure())

    # Keyboard shortcuts: Esc to hide, 1..9 for T1..T9, 0 for T10
    $form.KeyPreview = $true
    $form.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
            $timer.Stop()
            $clockTimer.Stop()
            $form.Visible = $false
            Trim-ProcessMemory
            return
        }

        $slot = switch ($e.KeyCode) {
            ([System.Windows.Forms.Keys]::D1)      { 1 }
            ([System.Windows.Forms.Keys]::NumPad1) { 1 }
            ([System.Windows.Forms.Keys]::D2)      { 2 }
            ([System.Windows.Forms.Keys]::NumPad2) { 2 }
            ([System.Windows.Forms.Keys]::D3)      { 3 }
            ([System.Windows.Forms.Keys]::NumPad3) { 3 }
            ([System.Windows.Forms.Keys]::D4)      { 4 }
            ([System.Windows.Forms.Keys]::NumPad4) { 4 }
            ([System.Windows.Forms.Keys]::D5)      { 5 }
            ([System.Windows.Forms.Keys]::NumPad5) { 5 }
            ([System.Windows.Forms.Keys]::D6)      { 6 }
            ([System.Windows.Forms.Keys]::NumPad6) { 6 }
            ([System.Windows.Forms.Keys]::D7)      { 7 }
            ([System.Windows.Forms.Keys]::NumPad7) { 7 }
            ([System.Windows.Forms.Keys]::D8)      { 8 }
            ([System.Windows.Forms.Keys]::NumPad8) { 8 }
            ([System.Windows.Forms.Keys]::D9)      { 9 }
            ([System.Windows.Forms.Keys]::NumPad9) { 9 }
            ([System.Windows.Forms.Keys]::D0)      { 10 }
            ([System.Windows.Forms.Keys]::NumPad0) { 10 }
            default { 0 }
        }

        if ($slot -ge 1 -and $slot -le 10) {
            $targetBtn = $btnTemplateList[$slot]
            if ($targetBtn -and $targetBtn.Visible -and $targetBtn.Tag) {
                $e.SuppressKeyPress = $true
                if (Set-ClipboardSingleSpaced $targetBtn.Tag) {
                    $joined = $targetBtn.Tag -join "`r`n"
                    [SDTool.ClipboardHistory]::Add($targetBtn.Text, $joined, $targetBtn.Tag, $true)
                    & $flashAndAutoHide $targetBtn
                }
            }
        }
    }.GetNewClosure())

    $view = @{
        Form             = $form
        ColLeft          = $colLeft
        ColRight         = $colRight
        TemplateButtons  = $btnTemplateList
        BtnTplMinus      = $btnTplMinus
        BtnTplPlus       = $btnTplPlus
        BtnEdit          = $btnEdit
        BtnExit          = $btnExit
        BtnHist          = $btnHist
        HistoryMenu      = $historyMenu
        LblTzHeader      = $lblTzHeader
        TzButtons        = $tzButtons
        TzInfoList       = $tzInfoList
        BtnOutage        = $btnOutage
        BtnPing          = $btnPing
        BtnXfer          = $btnXfer
        BtnKb            = $btnKb
        BtnDrive         = $btnDrive
        BtnPwd           = $btnPwd
        BtnCmd           = $btnCmd
        BtnLinks         = $btnLinks
        Timer            = $timer
        ClockTimer       = $clockTimer
        FlashTimer       = $flashTimer
        AutoHideTimer    = $autoHideTimer
        ToolTip          = $toolTip
        ContextMenu      = $themeContextMenu
        BuildThemeMenu   = $buildThemeMenu
        UpdateTimezones  = $updateTimezones
    }

    $view.RefreshTemplates = {
        $maxVis = [Math]::Max(1, [Math]::Min(10, [int]$cacheState.MaxVisibleTemplates))
        foreach ($i in 1..10) {
            $btn = $view.TemplateButtons[$i]
            if ($i -le $maxVis) {
                $btn.Visible = $true
                if ($cacheState.Templates.ContainsKey($i)) {
                    $item = $cacheState.Templates[$i]
                    $btn.Tag = $item.Lines
                    $btn.Text = if ($item.Alias) { "$i·$($item.Alias)" } else { "T$i" }
                    $btn.AccessibleDescription = "active"
                    $view.ToolTip.SetToolTip($btn, "[$($item.Header)]`n`n$($item.Body)")
                } else {
                    $btn.Tag = $null
                    $btn.Text = "T$i"
                    $btn.AccessibleDescription = "empty"
                    $slotTag = "{0:D2}" -f $i
                    $view.ToolTip.SetToolTip($btn, "Empty slot [$slotTag] - Click to open templates in Notepad")
                }
            } else {
                $btn.Visible = $false
            }
        }
        $view.BtnTplMinus.Enabled = ($maxVis -gt 1)
        $view.BtnTplPlus.Enabled  = ($maxVis -lt 10)
        if ($cacheState.OutageTemplate) {
            $o = $cacheState.OutageTemplate
            $view.BtnOutage.Tag = $o.Lines
            $view.ToolTip.SetToolTip($view.BtnOutage, "[$($o.Header)]`n`n$($o.Body)")
            $view.BtnOutage.Visible = $true
        } else {
            $view.BtnOutage.Visible = $false
        }
    }.GetNewClosure()

    $btnTplMinus.Add_Click({
        $cur = [int]$cacheState.MaxVisibleTemplates
        if ($cur -gt 1) {
            [void](Set-MaxVisibleTemplates ($cur - 1))
            & $view.RefreshTemplates
            Apply-Theme (Get-CurrentTheme)
        }
        $timer.Stop(); $timer.Start()
    }.GetNewClosure())

    $btnTplPlus.Add_Click({
        $cur = [int]$cacheState.MaxVisibleTemplates
        if ($cur -lt 10) {
            [void](Set-MaxVisibleTemplates ($cur + 1))
            & $view.RefreshTemplates
            Apply-Theme (Get-CurrentTheme)
        }
        $timer.Stop(); $timer.Start()
    }.GetNewClosure())

    $script:MainView = $view
    return $view
}
