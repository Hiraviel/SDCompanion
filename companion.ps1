# ==============================================================================
# SDCompanion: Master Orchestrator (companion.ps1)
# Execution: powershell -NoProfile -ExecutionPolicy Bypass -File .\companion.ps1
# ==============================================================================
[CmdletBinding()]
param()

# 1. Single Instance Protection (Mutex)
$mutexName = "Local\SDCompanion_SingleInstance_Mutex"
$createdNew = $false
$script:AppMutex = $null

try {
    $script:AppMutex = New-Object System.Threading.Mutex($true, $mutexName, [ref]$createdNew)
    if (-not $createdNew) {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show(
            "SD Companion is already running in the background.`n`nPress F8 or use the system tray icon. If unresponsive, end 'powershell.exe' in Task Manager and relaunch.",
            "SD Companion",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
        exit 0
    }
} catch {}

# 2. Assembly References & Global Exception Mode
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)

# 3. Environment & Module Imports
try {
    $scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }

    . (Join-Path $scriptDir "core\Logger.ps1")
    Initialize-CompanionLogger -BaseDir $scriptDir

    # Global WinForms UI & AppDomain unhandled exception logging
    [System.Windows.Forms.Application]::add_ThreadException({
        param($sender, $e)
        $ex = $e.Exception
        $msg = if ($ex) { $ex.ToString() } else { "Unknown UI thread exception" }
        Write-CompanionLog -Level "ERROR" -Message ("UI ThreadException: " + $msg)
        [System.Windows.Forms.MessageBox]::Show(
            "An unexpected UI error occurred:`n`n" + ($ex.Message) + "`n`nDetails saved to logs\companion.log.",
            "SD Companion - Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    })

    [System.AppDomain]::CurrentDomain.add_UnhandledException({
        param($sender, $e)
        $ex = $e.ExceptionObject
        $msg = if ($ex) { $ex.ToString() } else { "Unknown AppDomain exception" }
        Write-CompanionLog -Level "ERROR" -Message ("Unhandled AppDomain exception: " + $msg)
    })

    . (Join-Path $scriptDir "core\Security.ps1")
    . (Join-Path $scriptDir "core\Win32.ps1")
    . (Join-Path $scriptDir "core\Memory.ps1")
    . (Join-Path $scriptDir "core\Clipboard.ps1")
    . (Join-Path $scriptDir "core\Cache.ps1")
    . (Join-Path $scriptDir "core\Theme.ps1")

    . (Join-Path $scriptDir "ui\Controls.ps1")
    . (Join-Path $scriptDir "ui\LookupForm.ps1")
    . (Join-Path $scriptDir "ui\PingForm.ps1")
    . (Join-Path $scriptDir "ui\PasswordForm.ps1")
    . (Join-Path $scriptDir "ui\CommandsForm.ps1")
    . (Join-Path $scriptDir "ui\TimerForm.ps1")
    . (Join-Path $scriptDir "ui\MainForm.ps1")

    [void][SDTool.NativeMethods]::SetProcessDPIAware()
    Initialize-DataCache -BaseDir $scriptDir
    Initialize-ThemeManager -BaseDir $scriptDir

    # 4. Global Hotkey Receiver Setup
    $receiver = New-Object SDTool.HotkeyReceiver
    $receiverHandle = $receiver.Handle

    # 5. Clean Application Exit Routine
    $script:IsExiting = $false
    $script:TestMode  = $false
    function Get-IsTestMode { return [bool]$script:TestMode }
    function Set-TestMode { param([bool]$Enabled) $script:TestMode = $Enabled }
    $script:TestMode  = $false
    function Get-IsTestMode { return [bool]$script:TestMode }
    function Set-TestMode { param([bool]$Enabled) $script:TestMode = $Enabled }
    $script:TrayIcon = $null
    $onExit = {
        if ($script:IsExiting) { return }
        $script:IsExiting = $true
        Write-CompanionLog -Level "INFO" -Message "Shutting down SD Companion."

        try {
            if ($receiverHandle) {
                [void][SDTool.HotkeyReceiver]::UnregisterHotKey($receiverHandle, 100)
            }
            if ($script:TrayIcon) {
                $script:TrayIcon.Visible = $false
                if ($script:TrayIcon.ContextMenuStrip) { $script:TrayIcon.ContextMenuStrip.Dispose() }
                $script:TrayIcon.Dispose()
            }
            if ($script:PingView) {
                & $script:PingView.Cancel
                $script:PingView.Timer.Stop()
                $script:PingView.Timer.Dispose()
                if ($script:PingView.OutagePollTimer) { $script:PingView.OutagePollTimer.Stop(); $script:PingView.OutagePollTimer.Dispose() }
                if ($script:PingView.RangePollTimer) { $script:PingView.RangePollTimer.Stop(); $script:PingView.RangePollTimer.Dispose() }
                $script:PingView.Form.Close()
                $script:PingView.Form.Dispose()
            }
            if ($script:TimerView) {
                & $script:TimerView.ResetOnly
                $script:TimerView.TickTimer.Stop()
                $script:TimerView.TickTimer.Dispose()
                if ($script:TimerView.FlashTimer) { $script:TimerView.FlashTimer.Stop(); $script:TimerView.FlashTimer.Dispose() }
                $script:TimerView.ToolTip.Dispose()
                $script:TimerView.Form.Close()
                $script:TimerView.Form.Dispose()
            }
            if ($script:CommandsView) {
                $script:CommandsView.Timer.Stop()
                $script:CommandsView.Timer.Dispose()
                $script:CommandsView.DebounceTimer.Stop()
                $script:CommandsView.DebounceTimer.Dispose()
                $script:CommandsView.Form.Close()
                $script:CommandsView.Form.Dispose()
            }
            if ($script:PwdView) {
                & $script:PwdView.ClearSensitiveDisplay
                & $script:PwdView.ClearClipboardIfOwned
                $script:PwdView.ClipWipeTimer.Dispose()
                $script:PwdView.Form.Close()
                $script:PwdView.Form.Dispose()
            }
            foreach ($lv in $script:LookupViews) {
                $lv.Timer.Stop()
                $lv.Timer.Dispose()
                $lv.DebounceTimer.Stop()
                $lv.DebounceTimer.Dispose()
                $lv.Form.Close()
                $lv.Form.Dispose()
            }
            if ($script:MainView) {
                $script:MainView.Timer.Stop()
                $script:MainView.Timer.Dispose()
                $script:MainView.ClockTimer.Stop()
                $script:MainView.ClockTimer.Dispose()
                $script:MainView.FlashTimer.Stop()
                $script:MainView.FlashTimer.Dispose()
                $script:MainView.AutoHideTimer.Stop()
                $script:MainView.AutoHideTimer.Dispose()
                $script:MainView.HistoryMenu.Dispose()
                $script:MainView.ToolTip.Dispose()
                $script:MainView.ContextMenu.Dispose()
                $script:MainView.Form.Close()
                $script:MainView.Form.Dispose()
            }
            if ($receiver) {
                $receiver.Close()
                $receiver.Dispose()
            }
            if ($script:AppMutex) {
                $script:AppMutex.ReleaseMutex()
                $script:AppMutex.Dispose()
            }
        } catch {
            Write-CompanionLog -Level "WARN" -Message "Cleanup warning during exit: $($_.Exception.Message)"
        }
        [System.Windows.Forms.Application]::Exit()
        [System.Environment]::Exit(0)
    }

    $onReturnToMain = {
        $script:MainView.Form.Visible = $true
        $script:MainView.Form.Activate()
        $script:MainView.Timer.Stop()
        $script:MainView.Timer.Start()
        $script:MainView.ClockTimer.Start()
    }

    # 6. Instantiate Views
    $pingView = New-PingView -OnReturn $onReturnToMain -OnExit $onExit
    $pwdView      = New-PasswordView -OnReturn $onReturnToMain -OnExit $onExit
    $commandsView = New-CommandsView -BaseDir $scriptDir -OnReturn $onReturnToMain -OnExit $onExit
    $timerView    = New-TimerView -BaseDir $scriptDir -OnReturn $onReturnToMain -OnExit $onExit

    $xferView = New-LookupForm -Config @{
        Title             = "Transfers Directory"
        HeaderText        = "TRANSFER DIRECTORY (KB0015053)"
        Width             = 360
        Col1Header        = "Topic / Software"
        Col1Width         = 145
        Col2Header        = "Transfer Target"
        Col2Width         = 190
        Col1Prop          = "Item"
        Col2Prop          = "Target"
        CopyProp          = "Target"
        DefaultDetail     = "Click any row or press Enter to copy target"
        CopyStatusText    = "Copied to clipboard!"
        DataLoader        = { Load-TransfersData }
        FilePath          = $script:CacheState.TransfersFile
        BaseDir           = $scriptDir
        DefaultFileHeader = "# Format: Topic / Software, Transfer Target`r`n"
        OnReturn          = $onReturnToMain
        OnExit            = $onExit
    }

    $kbView = New-LookupForm -Config @{
        Title             = "Knowledge Base Quick Lookup"
        HeaderText        = "TOP KNOWLEDGE BASE ARTICLES"
        Width             = 420
        Col1Header        = "KB Article"
        Col1Width         = 110
        Col2Header        = "Topic / Description"
        Col2Width         = 280
        Col1Prop          = "KbNumber"
        Col2Prop          = "Desc"
        CopyProp          = "KbNumber"
        DefaultDetail     = "Click any row or press Enter to copy KB number"
        CopyStatusText    = "Copied KB number to clipboard!"
        DataLoader        = { Load-KbsData }
        FilePath          = $script:CacheState.KbsFile
        BaseDir           = $scriptDir
        DefaultFileHeader = "# Format: KB Number, Topic / Description`r`n"
        OnReturn          = $onReturnToMain
        OnExit            = $onExit
    }

    $driveView = New-LookupForm -Config @{
        Title             = "Network Drive Mapping Lookup"
        HeaderText        = "NETWORK DRIVES MAPPING (KB0042666)"
        Width             = 440
        Col1Header        = "Drive"
        Col1Width         = 65
        Col2Header        = "Network Path (UNC)"
        Col2Width         = 340
        Col1Prop          = "Drive"
        Col2Prop          = "Path"
        CopyProp          = "Path"
        DefaultDetail     = "Click any row or press Enter to copy UNC path"
        CopyStatusText    = "Copied UNC path to clipboard!"
        DataLoader        = { Load-DrivesData }
        FilePath          = $script:CacheState.DrivesFile
        BaseDir           = $scriptDir
        DefaultFileHeader = "# Format: Drive Letter, Network UNC Path`r`n"
        OnReturn          = $onReturnToMain
        OnExit            = $onExit
    }


    $linksView = New-LookupForm -Config @{
        Title             = "Quick Links & Portals"
        HeaderText        = "QUICK LINKS & PORTALS"
        Width             = 440
        Col1Header        = "Portal / Tool"
        Col1Width         = 145
        Col2Header        = "URL"
        Col2Width         = 265
        Col1Prop          = "Name"
        Col2Prop          = "Url"
        CopyProp          = "Url"
        DefaultDetail     = "Click to copy URL  |  Double-click or OPEN URL to launch"
        CopyStatusText    = "Copied URL to clipboard!"
        EnableOpenUrl     = $true
        DataLoader        = { Load-LinksData }
        FilePath          = $script:CacheState.LinksFile
        BaseDir           = $scriptDir
        DefaultFileHeader = "# Format: Portal / Tool Name, https://url`r`nGoogle Search, https://www.google.com`r`n"
        OnReturn          = $onReturnToMain
        OnExit            = $onExit
    }

    $mainView = New-MainView -BaseDir $scriptDir -OnExit $onExit `
        -OnOpenPing {
            $script:MainView.Timer.Stop()
            $script:MainView.ClockTimer.Stop()
            $script:MainView.Form.Visible = $false
            $pingView.Timer.Stop()
            $pingView.Form.Location = Get-ClampedScreenLocation -DesiredLocation $script:MainView.Form.Location -FormSize $pingView.Form.Size
            $pingView.Form.Visible = $true
            $pingView.Form.Activate()
        } `
        -OnOpenXfer {
            $script:MainView.Timer.Stop()
            $script:MainView.ClockTimer.Stop()
            $script:MainView.Form.Visible = $false
            & $xferView.OpenAt $script:MainView.Form.Location
        } `
        -OnOpenKb {
            $script:MainView.Timer.Stop()
            $script:MainView.ClockTimer.Stop()
            $script:MainView.Form.Visible = $false
            & $kbView.OpenAt $script:MainView.Form.Location
        } `
        -OnOpenDrive {
            $script:MainView.Timer.Stop()
            $script:MainView.ClockTimer.Stop()
            $script:MainView.Form.Visible = $false
            & $driveView.OpenAt $script:MainView.Form.Location
        } `
        -OnOpenPwd {
            $script:MainView.Timer.Stop()
            $script:MainView.ClockTimer.Stop()
            $script:MainView.Form.Visible = $false
            & $pwdView.GenerateNew
            $pwdView.Form.Location = Get-ClampedScreenLocation -DesiredLocation $script:MainView.Form.Location -FormSize $pwdView.Form.Size
            $pwdView.Form.Visible = $true
            $pwdView.Form.Activate()
        } `
        -OnOpenCmd {
            $script:MainView.Timer.Stop()
            $script:MainView.ClockTimer.Stop()
            $script:MainView.Form.Visible = $false
            & $commandsView.OpenAt $script:MainView.Form.Location
        } `
        -OnOpenLinks {
            $script:MainView.Timer.Stop()
            $script:MainView.ClockTimer.Stop()
            $script:MainView.Form.Visible = $false
            & $linksView.OpenAt $script:MainView.Form.Location
        } `
        -OnTimer {
            if (-not (& $timerView.IsActiveRunning)) { & $timerView.ResetAndStart }
            $timerView.Form.Location = Get-ClampedScreenLocation -DesiredLocation $script:MainView.Form.Location -FormSize $timerView.Form.Size
            $timerView.Form.Visible = $true
            $timerView.Form.Activate()
        } `
        -IsSubFormVisible {
            ($pingView.Form.Visible) -or
            ($xferView.Form.Visible) -or
            ($kbView.Form.Visible) -or
            ($driveView.Form.Visible) -or
            ($pwdView.Form.Visible) -or
            ($commandsView.Form.Visible) -or
            ($linksView.Form.Visible) -or
            ($timerView.Form.Visible)
        } `
        -IsTimerRunning { & $timerView.IsActiveRunning } `
        -IsPingRunning  { & $pingView.IsActiveRunning }

    # 7. Initial Data Load & Theme Application
    [void](Load-MaxVisibleTemplates)
    [void](Load-TemplatesData -Force $true)
    & $mainView.RefreshTemplates
    & $mainView.UpdateTimezones
    Apply-Theme $script:CurrentTheme

    # 8. Toggle Helper (Shared by F8 Hotkey & System Tray)
    $toggleCompanion = {
        if ($pwdView.Form.Visible) {
            $pwdView.Form.Visible = $false
            & $pwdView.ClearSensitiveDisplay
            Trim-ProcessMemory
            return
        }
        if ($commandsView.Form.Visible) {
            $commandsView.Timer.Stop()
            $commandsView.DebounceTimer.Stop()
            $commandsView.Form.Visible = $false
            Trim-ProcessMemory
            return
        }
        if ($timerView.Form.Visible) {
            $wasRunning = (& $timerView.IsActiveRunning)
            if (-not $wasRunning) { & $timerView.ResetOnly }
            $timerView.Form.Visible = $false
            if ($wasRunning) {
                $mousePos = [System.Windows.Forms.Cursor]::Position
                $desired = New-Object System.Drawing.Point(($mousePos.X + 20), ($mousePos.Y - 10))
                $mainView.Form.Location = Get-ClampedScreenLocation -DesiredLocation $desired -FormSize $mainView.Form.Size
                $mainView.Form.Visible = $true
                $mainView.Form.Activate()
                $mainView.Timer.Stop(); $mainView.Timer.Start()
                $mainView.ClockTimer.Start()
            } else {
                Trim-ProcessMemory
            }
            return
        }
        foreach ($lv in @($driveView, $kbView, $xferView, $linksView)) {
            if ($lv.Form.Visible) {
                $lv.Timer.Stop()
                $lv.DebounceTimer.Stop()
                $lv.Form.Visible = $false
                Trim-ProcessMemory
                return
            }
        }
        if ($pingView.Form.Visible) {
            $pingRunning = (& $pingView.IsActiveRunning)
            $pingView.Timer.Stop()
            if (-not $pingRunning) { & $pingView.Cancel }
            $pingView.Form.Visible = $false
            if ($pingRunning) {
                $mousePos = [System.Windows.Forms.Cursor]::Position
                $desired = New-Object System.Drawing.Point(($mousePos.X + 20), ($mousePos.Y - 10))
                $mainView.Form.Location = Get-ClampedScreenLocation -DesiredLocation $desired -FormSize $mainView.Form.Size
                $mainView.Form.Visible = $true
                $mainView.Form.Activate()
                $mainView.Timer.Stop(); $mainView.Timer.Start()
                $mainView.ClockTimer.Start()
            } else {
                Trim-ProcessMemory
            }
            return
        }

        if ($mainView.Form.Visible) {
            $mainView.Timer.Stop()
            $mainView.ClockTimer.Stop()
            $mainView.Form.Visible = $false
            Trim-ProcessMemory
        } else {
            if (Load-TemplatesData) {
                & $mainView.RefreshTemplates
            }
            & $mainView.UpdateTimezones

            $mousePos = [System.Windows.Forms.Cursor]::Position
            $desired = New-Object System.Drawing.Point(($mousePos.X + 20), ($mousePos.Y - 10))
            $mainView.Form.Location = Get-ClampedScreenLocation -DesiredLocation $desired -FormSize $mainView.Form.Size
            $mainView.Form.Visible = $true
            $mainView.Form.Activate()
            $mainView.Timer.Stop()
            $mainView.Timer.Start()
            $mainView.ClockTimer.Start()
        }
    }

    $receiver.add_OnHotkeyPressed($toggleCompanion)

    # 9. System Tray Fallback Icon (useful if F8 is captured by VDI/RDP)
    $trayMenu = New-Object System.Windows.Forms.ContextMenuStrip
    $trayShow = $trayMenu.Items.Add("Toggle Dock (F8)")
    $trayShow.Add_Click($toggleCompanion)
    $trayReload = $trayMenu.Items.Add("Reload All Data")
    $trayReload.Add_Click({
        [void](Load-MaxVisibleTemplates)
    [void](Load-TemplatesData -Force $true)
        [void](Load-TransfersData -Force $true)
        [void](Load-KbsData -Force $true)
        [void](Load-DrivesData -Force $true)
        [void](Load-CommandsData -Force $true)
        [void](Load-LinksData -Force $true)
        & $mainView.RefreshTemplates
        Write-CompanionLog -Level "INFO" -Message "Manual cache reload triggered from tray."
    })
    [void]$trayMenu.Items.Add("-")
    $trayExit = $trayMenu.Items.Add("Exit SD Companion")
    $trayExit.Add_Click($onExit)

    $trayIcon = New-Object System.Windows.Forms.NotifyIcon
    $trayIcon.Icon = [System.Drawing.SystemIcons]::Application
    $trayIcon.Text = "SD Companion (Press F8)"
    $trayIcon.ContextMenuStrip = $trayMenu
    $trayIcon.Visible = $true
    $trayIcon.Add_DoubleClick($toggleCompanion)
    $script:TrayIcon = $trayIcon

    # 10. Register F8 Hotkey & Trim Working Set
    $regSuccess = [SDTool.HotkeyReceiver]::RegisterHotKey($receiverHandle, 100, 0, [SDTool.HotkeyReceiver]::VK_F8)
    if (-not $regSuccess) {
        $winErr = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
        Write-CompanionLog -Level "ERROR" -Message "Failed to register F8 global hotkey (Win32Error=$winErr)."
        [System.Windows.Forms.MessageBox]::Show(
            "Could not register the F8 shortcut (Error $winErr).`n`nAnother instance may already be running. Open Task Manager (Ctrl + Shift + Esc), end any stale 'powershell.exe' processes, and launch again.",
            "SD Companion - F8 Shortcut Busy",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        ) | Out-Null
        & $onExit
    }

    Write-CompanionLog -Level "INFO" -Message "SD Companion started successfully."
    Trim-ProcessMemory

    # Startup ready toast (non-activating, auto-hides after 2.5s)
    $hr = [System.DateTime]::Now.Hour
    $greeting = if ($hr -ge 5 -and $hr -lt 12) {
        "Good morning"
    } elseif ($hr -ge 12 -and $hr -lt 18) {
        "Good afternoon"
    } else {
        "Good evening"
    }
    $tObj = $script:Themes[(Get-CurrentTheme)]
    $toastOverlay = New-Object SDTool.RecordingOverlay
    $toastOverlay.ShowToast("$greeting. I'm ready... (F8)", $tObj.RightColBg, $tObj.TextPrimary)
    $startupToastTimer = New-Object System.Windows.Forms.Timer
    $startupToastTimer.Interval = 2500
    $startupToastTimer.Add_Tick({
        param($s, $e)
        $s.Stop()
        if ($toastOverlay -and -not $toastOverlay.IsDisposed) {
            $toastOverlay.Close()
            $toastOverlay.Dispose()
        }
        $s.Dispose()
        Trim-ProcessMemory
    }.GetNewClosure())
    $startupToastTimer.Start()

    # 11. Run WinForms Message Loop
    [System.Windows.Forms.Application]::Run($receiver)
} catch {
    $errMsg = $_.Exception.Message + "`n" + $_.ScriptStackTrace
    if (Get-Command Write-CompanionLog -ErrorAction SilentlyContinue) {
        Write-CompanionLog -Level "ERROR" -Message ("Unhandled startup/runtime error: " + $errMsg)
    }
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
        [System.Windows.Forms.MessageBox]::Show(
            "SD Companion encountered an error:`n`n" + $_.Exception.Message + "`n`nSee logs\companion.log for details.",
            "SD Companion - Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    } catch {}
    exit 1
}
