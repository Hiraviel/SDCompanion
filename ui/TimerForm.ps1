# ui/TimerForm.ps1 - Dual-Mode Timer: 5-Min Wait Timer & No Dead Air Repeating Reminder

function New-TimerView {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][scriptblock]$OnReturn,
        [Parameter(Mandatory = $true)][scriptblock]$OnExit
    )

    $themes = $script:Themes
    $frm = New-Object System.Windows.Forms.Form
    $frm.Text = "SD Timer"
    $frm.Size = New-Object System.Drawing.Size(288, 208)
    $frm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $frm.TopMost = $true
    $frm.ShowInTaskbar = $false
    $frm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $frm.KeyPreview = $true
    Enable-DoubleBuffering $frm

    # Top Mode Switcher + Dead Air Interval Stepper + Counter Badge
    $btnModeWait    = New-FlatButton -Text "Wait 5m"  -Width 66 -Height 20 -Location (New-Object System.Drawing.Point(10, 7))  -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $btnModeDeadAir = New-FlatButton -Text "Dead Air" -Width 68 -Height 20 -Location (New-Object System.Drawing.Point(80, 7))  -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    $btnIntDown = New-FlatButton -Text "-"  -Width 18 -Height 20 -Location (New-Object System.Drawing.Point(154, 7)) -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $lblInt     = New-Object System.Windows.Forms.Label
    $lblInt.Text = "3m"
    $lblInt.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
    $lblInt.Location = New-Object System.Drawing.Point(173, 7)
    $lblInt.Size = New-Object System.Drawing.Size(24, 20)
    $lblInt.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $btnIntUp   = New-FlatButton -Text "+"  -Width 18 -Height 20 -Location (New-Object System.Drawing.Point(198, 7)) -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    $lblCount = New-Object System.Windows.Forms.Label
    $lblCount.Text = "#0"
    $lblCount.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
    $lblCount.Location = New-Object System.Drawing.Point(220, 7)
    $lblCount.Size = New-Object System.Drawing.Size(58, 20)
    $lblCount.TextAlign = [System.Drawing.ContentAlignment]::MiddleRight

    $frm.Controls.AddRange(@($btnModeWait, $btnModeDeadAir, $btnIntDown, $lblInt, $btnIntUp, $lblCount))

    # 7-Segment Display
    $display = New-Object SDTool.SevenSegmentDisplay
    $display.Location = New-Object System.Drawing.Point(10, 32)
    $display.Size = New-Object System.Drawing.Size(268, 78)
    $display.DisplayText = "05:00"
    $frm.Controls.Add($display)

    $toolTip = New-Object System.Windows.Forms.ToolTip
    $toolTip.AutoPopDelay = 5000
    $toolTip.InitialDelay = 150
    $toolTip.SetToolTip($display, "Click display to copy wait/check-in summary")
    $toolTip.SetToolTip($btnIntDown, "Decrease interval in minutes (saved to data\timer.cfg)")
    $toolTip.SetToolTip($btnIntUp, "Increase interval in minutes (saved to data\timer.cfg)")

    # Bottom 4-button row
    $btnPause   = New-FlatButton -Text "Pause"   -Width 64 -Height 26 -Location (New-Object System.Drawing.Point(10, 118))  -Font (New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold))
    $btnAction  = New-FlatButton -Text "Restart" -Width 64 -Height 26 -Location (New-Object System.Drawing.Point(78, 118))  -Font (New-Object System.Drawing.Font("Segoe UI", 8))
    $btnReturn  = New-FlatButton -Text "< Return" -Width 66 -Height 26 -Location (New-Object System.Drawing.Point(146, 118)) -Font (New-Object System.Drawing.Font("Segoe UI", 8))
    $btnExit    = New-FlatButton -Text "X Exit"  -Width 62 -Height 26 -Location (New-Object System.Drawing.Point(216, 118)) -Font (New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold))
    $frm.Controls.AddRange(@($btnPause, $btnAction, $btnReturn, $btnExit))

    $btnAlertToggle = New-FlatButton -Text "Alerts: ON" -Width 268 -Height 20 -Location (New-Object System.Drawing.Point(10, 150)) -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $toolTip.SetToolTip($btnAlertToggle, "Toggle soft beep & visual flash for Dead Air (saved to data\timer.cfg)")
    $frm.Controls.Add($btnAlertToggle)

    $lblStatus = New-Object System.Windows.Forms.Label
    $lblStatus.Text = "Click display anytime to copy wait note"
    $lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 7.5)
    $lblStatus.Location = New-Object System.Drawing.Point(10, 175)
    $lblStatus.Size = New-Object System.Drawing.Size(268, 24)
    $lblStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $frm.Controls.Add($lblStatus)

    $tickTimer = New-Object System.Windows.Forms.Timer
    $tickTimer.Interval = 200

    $initCfg = Load-TimerConfig
    $sw = [System.Diagnostics.Stopwatch]::new()
    $state = [PSCustomObject]@{
        Mode             = "Wait"   # "Wait" or "DeadAir"
        StartTime        = [DateTime]::Now
        IsPaused         = $false
        IsFinished       = $false
        WaitMinutes      = $initCfg.WaitMinutes
        DeadAirMinutes   = $initCfg.DeadAirMinutes
        DeadAirAlerts    = $initCfg.DeadAirAlerts
        FlashStep        = 0
        TotalSeconds     = ($initCfg.WaitMinutes * 60)
        DeadAirCount     = 0
        SessionLogged    = $false
        HasActivity      = $false
        CurrentThemeKey  = "Dark"
    }

    $flashTimer = New-Object System.Windows.Forms.Timer
    $flashTimer.Interval = 130
    $flashTimer.Add_Tick({
        $state.FlashStep++
        $t = if ($themes.ContainsKey($state.CurrentThemeKey)) { $themes[$state.CurrentThemeKey] } else { $themes["Dark"] }
        if ($state.FlashStep -ge 6) {
            $flashTimer.Stop()
            $frm.BackColor        = $t.RightColBg
            $display.BackColor    = $t.ConsoleBg
            $display.SegmentColor = $t.ConsoleFg
            return
        }
        if (($state.FlashStep % 2) -eq 1) {
            $frm.BackColor        = $t.BtnStartBg
            $display.BackColor    = $t.BtnStartBg
            $display.SegmentColor = $t.BtnStartFg
        } else {
            $frm.BackColor        = $t.RightColBg
            $display.BackColor    = $t.ConsoleBg
            $display.SegmentColor = $t.ConsoleFg
        }
    }.GetNewClosure())

    $triggerDeadAirAlert = {
        if (-not $state.DeadAirAlerts) { return }
        try {
            [System.Console]::Beep(784, 120)
        } catch {
            try { [System.Media.SystemSounds]::Beep.Play() } catch { }
        }
        $state.FlashStep = 0
        $flashTimer.Stop()
        $flashTimer.Start()
    }.GetNewClosure()

    $view = [PSCustomObject]@{
        Form           = $frm
        Display        = $display
        BtnModeWait    = $btnModeWait
        BtnModeDeadAir = $btnModeDeadAir
        BtnIntDown     = $btnIntDown
        LblInt         = $lblInt
        BtnIntUp       = $btnIntUp
        LblCount       = $lblCount
        LblStatus      = $lblStatus
        BtnPause       = $btnPause
        BtnAction      = $btnAction
        BtnReturn      = $btnReturn
        BtnExit        = $btnExit
        BtnAlertToggle = $btnAlertToggle
        TickTimer      = $tickTimer
        FlashTimer     = $flashTimer
        ToolTip        = $toolTip
        Stopwatch      = $sw
        State          = $state
    }

    # Drag support
    $dragState = [PSCustomObject]@{ Dragging = $false; StartPt = [System.Drawing.Point]::Empty }
    $onMouseDown = {
        param($s, $e)
        if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) {
            $dragState.Dragging = $true
            $dragState.StartPt = New-Object System.Drawing.Point($e.X, $e.Y)
        }
    }.GetNewClosure()
    $onMouseMove = {
        param($s, $e)
        if ($dragState.Dragging) {
            $pt = $frm.PointToScreen((New-Object System.Drawing.Point($e.X, $e.Y)))
            $frm.Location = New-Object System.Drawing.Point(($pt.X - $dragState.StartPt.X), ($pt.Y - $dragState.StartPt.Y))
        }
    }.GetNewClosure()
    $onMouseUp = { $dragState.Dragging = $false }.GetNewClosure()

    foreach ($c in @($frm, $lblStatus, $lblCount, $lblInt)) {
        $c.Add_MouseDown($onMouseDown)
        $c.Add_MouseMove($onMouseMove)
        $c.Add_MouseUp($onMouseUp)
    }

    $flushDeadAirLog = {
        if ($state.Mode -eq "DeadAir" -and -not $state.SessionLogged -and ($state.DeadAirCount -gt 0 -or ($state.HasActivity -and $sw.Elapsed.TotalSeconds -ge 1))) {
            Write-DeadAirSessionLog -StartTime $state.StartTime -EndTime ([DateTime]::Now) `
                -Count $state.DeadAirCount -IntervalMinutes $state.DeadAirMinutes
            $state.SessionLogged = $true
        }
    }.GetNewClosure()

    $syncModeUi = {
        $isDead = ($state.Mode -eq "DeadAir")
        $btnIntDown.Visible = $true
        $lblInt.Visible     = $true
        $btnIntUp.Visible   = $true
        $lblCount.Visible   = $isDead
        $activeMin          = if ($isDead) { $state.DeadAirMinutes } else { $state.WaitMinutes }
        $lblInt.Text        = "${activeMin}m"
        $btnModeWait.Text   = "Wait $($state.WaitMinutes)m"
        $lblCount.Text      = "#$($state.DeadAirCount)"
        $btnAction.Text     = if ($isDead) { "Stop" } else { "Restart" }
        $btnAlertToggle.Text = if ($state.DeadAirAlerts) { "Alerts: ON (Beep + Flash)" } else { "Alerts: OFF (Silent)" }

        $t = if ($themes.ContainsKey($state.CurrentThemeKey)) { $themes[$state.CurrentThemeKey] } else { $themes["Dark"] }
        if ($isDead) {
            $btnModeDeadAir.BackColor = $t.BtnStartBg;  $btnModeDeadAir.ForeColor = $t.BtnStartFg
            $btnModeWait.BackColor    = $t.BtnReturnBg; $btnModeWait.ForeColor    = $t.BtnReturnFg
        } else {
            $btnModeWait.BackColor    = $t.BtnStartBg;  $btnModeWait.ForeColor    = $t.BtnStartFg
            $btnModeDeadAir.BackColor = $t.BtnReturnBg; $btnModeDeadAir.ForeColor = $t.BtnReturnFg
        }
    }.GetNewClosure()

    $startSession = {
        param([string]$TargetMode)
        & $flushDeadAirLog
        $flashTimer.Stop()
        $tickTimer.Stop()
        $sw.Reset()
        if ($TargetMode) { $state.Mode = $TargetMode }

        $cfg = Load-TimerConfig
        $state.WaitMinutes    = $cfg.WaitMinutes
        $state.DeadAirMinutes = $cfg.DeadAirMinutes
        $state.DeadAirAlerts  = $cfg.DeadAirAlerts
        $state.StartTime      = [DateTime]::Now
        $state.IsPaused       = $false
        $state.IsFinished     = $false
        $state.DeadAirCount   = 0
        $state.SessionLogged  = $false
        $state.HasActivity    = $true

        if ($state.Mode -eq "DeadAir") {
            $state.TotalSeconds   = $state.DeadAirMinutes * 60
            $display.DisplayText  = ("{0:D2}:00" -f $state.DeadAirMinutes)
            $lblStatus.Text       = "No Dead Air active ($($state.DeadAirMinutes)m cycle)..."
        } else {
            $state.TotalSeconds   = $state.WaitMinutes * 60
            $display.DisplayText  = ("{0:D2}:00" -f $state.WaitMinutes)
            $lblStatus.Text       = "Running ($($state.WaitMinutes)m)... Click display to copy"
        }

        $btnPause.Enabled = $true
        $btnPause.Text    = "Pause"
        & $syncModeUi
        $sw.Start()
        $tickTimer.Start()
    }.GetNewClosure()

    $resetOnly = {
        & $flushDeadAirLog
        $flashTimer.Stop()
        $tickTimer.Stop()
        $sw.Reset()
        $state.IsPaused      = $false
        $state.IsFinished    = $false
        $state.DeadAirCount  = 0
        $state.SessionLogged = $false
        $state.HasActivity   = $false
        $btnPause.Enabled    = $true
        $btnPause.Text       = "Pause"
        if ($state.Mode -eq "DeadAir") {
            $display.DisplayText = ("{0:D2}:00" -f $state.DeadAirMinutes)
            $lblStatus.Text      = "Stopped. Click Dead Air to begin"
        } else {
            $display.DisplayText = ("{0:D2}:00" -f $state.WaitMinutes)
            $lblStatus.Text      = "Click display anytime to copy wait note"
        }
        & $syncModeUi
    }.GetNewClosure()

    $tickTimer.Add_Tick({
        $elapsedSec = $sw.Elapsed.TotalSeconds
        $remSec = [Math]::Max(0, [int][Math]::Ceiling($state.TotalSeconds - $elapsedSec))
        $mm = [int][Math]::Floor($remSec / 60)
        $ss = $remSec % 60
        $display.DisplayText = ("{0:D2}:{1:D2}" -f $mm, $ss)

        if ($remSec -le 0) {
            if ($state.Mode -eq "DeadAir") {
                $state.DeadAirCount++
                $lblCount.Text = "#$($state.DeadAirCount)"
                $lblStatus.Text = "Check-in #$($state.DeadAirCount) needed! Restarted ($($state.DeadAirMinutes)m)."
                & $triggerDeadAirAlert
                $sw.Restart()
                $display.DisplayText = ("{0:D2}:00" -f $state.DeadAirMinutes)
            } elseif (-not $state.IsFinished) {
                $state.IsFinished = $true
                $state.IsPaused = $false
                $sw.Stop()
                $flashTimer.Stop()
        $tickTimer.Stop()
                $display.DisplayText = "00:00"
                $btnPause.Enabled = $false
                $btnPause.Text = "Pause"
                $lblStatus.Text = "Time up (00:00)! Click display to copy."
                [System.Media.SystemSounds]::Exclamation.Play()
            }
        }
    }.GetNewClosure())

    $display.Add_Click({
        if ($state.Mode -eq "DeadAir") {
            $note = "Call check-in count: $($state.DeadAirCount) (started $($state.StartTime.ToString('HH:mm')))."
            if (Set-SafeClipboardText $note) {
                [SDTool.ClipboardHistory]::Add("DeadAir", $note, $null, $false)
                $lblStatus.Text = "Copied check-in summary (#$($state.DeadAirCount))!"
            }
            return
        }

        $elapsed = $sw.Elapsed
        if ($elapsed.TotalSeconds -gt $state.TotalSeconds) {
            $elapsed = [TimeSpan]::FromSeconds($state.TotalSeconds)
        }
        $totalSec = [int][Math]::Round($elapsed.TotalSeconds)
        $mins = [int][Math]::Floor($totalSec / 60)
        $secs = $totalSec % 60
        $durText = if ($mins -gt 0 -and $secs -gt 0) { "$mins min $secs sec" } elseif ($mins -gt 0) { "$mins min" } else { "$secs sec" }

        $startLocal = $state.StartTime
        $endLocal   = $startLocal.Add($elapsed)
        $note = "Waited for user $durText (from $($startLocal.ToString('HH:mm')) to $($endLocal.ToString('HH:mm')))."

        if (Set-SafeClipboardText $note) {
            [SDTool.ClipboardHistory]::Add("Timer", $note, $null, $false)
            $lblStatus.Text = "Copied ($($startLocal.ToString('HH:mm')) - $($endLocal.ToString('HH:mm')))!"
        } else {
            $lblStatus.Text = "Clipboard error!"
        }
    }.GetNewClosure())

    $btnModeWait.Add_Click({ & $startSession "Wait" }.GetNewClosure())
    $btnModeDeadAir.Add_Click({ & $startSession "DeadAir" }.GetNewClosure())

    $changeInterval = {
        param([int]$Delta)
        if ($state.Mode -eq "DeadAir") {
            $saved = Save-TimerConfig -WaitMinutes $state.WaitMinutes -DeadAirMinutes ($state.DeadAirMinutes + $Delta) -DeadAirAlerts $state.DeadAirAlerts
            $state.DeadAirMinutes = $saved.DeadAirMinutes
            $next = $saved.DeadAirMinutes
        } else {
            $saved = Save-TimerConfig -WaitMinutes ($state.WaitMinutes + $Delta) -DeadAirMinutes $state.DeadAirMinutes -DeadAirAlerts $state.DeadAirAlerts
            $state.WaitMinutes = $saved.WaitMinutes
            $next = $saved.WaitMinutes
        }
        $state.TotalSeconds = $next * 60
        $state.StartTime = [DateTime]::Now
        $state.IsFinished = $false
        $state.IsPaused = $false
        $state.HasActivity = $true
        $btnPause.Enabled = $true
        $btnPause.Text = "Pause"
        $sw.Restart()
        $tickTimer.Start()
        $display.DisplayText = ("{0:D2}:00" -f $next)
        $lblStatus.Text = "Interval set to ${next}m (saved to data\timer.cfg)"
        & $syncModeUi
    }.GetNewClosure()


    $btnAlertToggle.Add_Click({
        $nextAlerts = -not $state.DeadAirAlerts
        $saved = Save-TimerConfig -WaitMinutes $state.WaitMinutes -DeadAirMinutes $state.DeadAirMinutes -DeadAirAlerts $nextAlerts
        $state.DeadAirAlerts = $saved.DeadAirAlerts
        & $syncModeUi
        $lblStatus.Text = if ($saved.DeadAirAlerts) { "Alerts enabled (saved to timer.cfg)" } else { "Alerts muted (saved to timer.cfg)" }
    }.GetNewClosure())

    $btnIntDown.Add_Click({ & $changeInterval -1 }.GetNewClosure())
    $btnIntUp.Add_Click({ & $changeInterval 1 }.GetNewClosure())

    $btnPause.Add_Click({
        if ($state.IsFinished) { return }
        if ($state.IsPaused) {
            $sw.Start()
            $tickTimer.Start()
            $state.IsPaused = $false
            $btnPause.Text = "Pause"
            $lblStatus.Text = if ($state.Mode -eq "DeadAir") { "No Dead Air resumed ($($state.DeadAirMinutes)m)..." } else { "Running... Click display to copy note" }
        } else {
            $sw.Stop()
            $flashTimer.Stop()
        $tickTimer.Stop()
            $state.IsPaused = $true
            $btnPause.Text = "Resume"
            $lblStatus.Text = "Paused."
        }
    }.GetNewClosure())

    $btnAction.Add_Click({
        if ($state.Mode -eq "DeadAir") {
            $willLog = ($state.DeadAirCount -gt 0 -or ($state.HasActivity -and $sw.Elapsed.TotalSeconds -ge 1))
            & $resetOnly
            if ($willLog) { $lblStatus.Text = "Session logged to logs\dead_air.log!" }
        } else {
            & $startSession "Wait"
        }
    }.GetNewClosure())

    $doReturn = {
        & $resetOnly
        $frm.Visible = $false
        & $OnReturn
    }.GetNewClosure()

    $btnReturn.Add_Click($doReturn)
    $btnExit.Add_Click({
        & $flushDeadAirLog
        & $OnExit
    }.GetNewClosure())

    $frm.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
            $e.SuppressKeyPress = $true
            & $doReturn
        }
    }.GetNewClosure())

    $resetAndStart = { & $startSession $state.Mode }.GetNewClosure()

    $applyTheme = {
        param([string]$ThemeKey)
        $state.CurrentThemeKey = $ThemeKey
        $t = if ($themes.ContainsKey($ThemeKey)) { $themes[$ThemeKey] } else { $themes["Dark"] }
        $frm.BackColor        = $t.RightColBg
        $display.BackColor    = $t.ConsoleBg
        $display.SegmentColor = $t.ConsoleFg
        $lblStatus.ForeColor  = $t.TextMuted
        $lblInt.ForeColor     = $t.TextPrimary
        $lblCount.ForeColor   = $t.TextSecondary

        $btnIntDown.BackColor = $t.BtnReturnBg; $btnIntDown.ForeColor = $t.BtnReturnFg
        $btnIntUp.BackColor   = $t.BtnReturnBg; $btnIntUp.ForeColor   = $t.BtnReturnFg
        $btnPause.BackColor   = $t.BtnStartBg;  $btnPause.ForeColor   = $t.BtnStartFg
        $btnAction.BackColor  = $t.BtnReturnBg; $btnAction.ForeColor  = $t.BtnReturnFg
        $btnReturn.BackColor  = $t.BtnReturnBg; $btnReturn.ForeColor  = $t.BtnReturnFg
        $btnExit.BackColor    = $t.BtnExitBg;   $btnExit.ForeColor    = $t.BtnExitFg
        $btnAlertToggle.BackColor = $t.BtnReturnBg; $btnAlertToggle.ForeColor = $t.BtnReturnFg

        & $syncModeUi
        $frm.Invalidate()
    }.GetNewClosure()

    $view | Add-Member -NotePropertyName ResetAndStart -NotePropertyValue $resetAndStart
    $view | Add-Member -NotePropertyName ResetOnly     -NotePropertyValue $resetOnly
    $view | Add-Member -NotePropertyName ApplyTheme    -NotePropertyValue $applyTheme
    $isActiveRunning = { return [bool]($state.HasActivity -and -not $state.IsFinished) }.GetNewClosure()
    $view | Add-Member -NotePropertyName IsActiveRunning -NotePropertyValue $isActiveRunning

    return $view
}
