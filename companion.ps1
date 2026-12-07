# ==============================================================================
# SDCompanion: Master Orchestrator (companion.ps1)
# Execution: powershell -ExecutionPolicy Bypass -File .\companion.ps1
# ==============================================================================

# 1. Single Instance Protection (Mutex)
$mutexName = "Local\SDCompanion_SingleInstance_Mutex"
$createdNew = $false
try {
    $global:appMutex = New-Object System.Threading.Mutex($true, $mutexName, [ref]$createdNew)
    if (-not $createdNew) {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show(
            "SD Companion is already running in the background.`n`nIf it does not respond to F8, open Task Manager (Ctrl + Shift + Esc), end any 'powershell.exe' processes, and launch again.",
            "SD Companion",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        )
        exit 0
    }
} catch {}

# 2. Assembly References
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# 3. Environment & Module Imports
$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }

# Load Core Modules
. (Join-Path $scriptDir "core\Win32.ps1")
. (Join-Path $scriptDir "core\Memory.ps1")
. (Join-Path $scriptDir "core\Clipboard.ps1")
. (Join-Path $scriptDir "core\Cache.ps1")
. (Join-Path $scriptDir "core\Theme.ps1")

# Load UI Modules
. (Join-Path $scriptDir "ui\Controls.ps1")
. (Join-Path $scriptDir "ui\MainForm.ps1")
. (Join-Path $scriptDir "ui\PingForm.ps1")
. (Join-Path $scriptDir "ui\TransfersForm.ps1")
. (Join-Path $scriptDir "ui\KbsForm.ps1")
. (Join-Path $scriptDir "ui\DrivesForm.ps1")
. (Join-Path $scriptDir "ui\PasswordForm.ps1")

# 4. Global Hotkey Receiver Setup
$receiver = New-Object SDTool.HotkeyReceiver
$receiverHandle = $receiver.Handle

# 5. Clean Application Exit Routine
function Exit-Application {
    try {
        if ($receiverHandle) {
            [SDTool.HotkeyReceiver]::UnregisterHotKey($receiverHandle, 100)
        }
        $pwdForm.Close()
        $driveForm.Close()
        $kbForm.Close()
        $xferForm.Close()
        $pingForm.Close()
        $form.Close()
        $receiver.Close()
        if ($global:appMutex) {
            $global:appMutex.ReleaseMutex()
            $global:appMutex.Dispose()
        }
    } catch {}
    [System.Windows.Forms.Application]::Exit()
    [System.Environment]::Exit(0)
}

# Connect Exit Buttons
$btnExit.Add_Click({ Exit-Application })
$btnPingExit.Add_Click({ Exit-Application })
$btnXferExit.Add_Click({ Exit-Application })
$btnKbExit.Add_Click({ Exit-Application })
$btnDriveExit.Add_Click({ Exit-Application })
$btnPwdExit.Add_Click({ Exit-Application })

# 6. Wire Sub-module Navigation
$btnPing.Add_Click({
    $timer.Stop()
    $form.Visible = $false
    $pingTimer.Stop()
    $pingForm.Location = $form.Location
    $pingForm.Visible = $true
    $pingForm.Activate()
})

$btnXfer.Add_Click({
    $timer.Stop()
    $form.Visible = $false
    Load-TransfersData
    $txtSearch.Text = ""
    Filter-TransfersList ""
    $lblXferDetail.Text = "Click any row to copy the transfer target"
    $lblXferStatus.Text = ""
    $xferForm.Location = $form.Location
    $xferForm.Visible = $true
    $xferForm.Activate()
    $xferTimer.Stop()
    $xferTimer.Start()
})

$btnKb.Add_Click({
    $timer.Stop()
    $form.Visible = $false
    Load-KbsData
    $txtKbSearch.Text = ""
    Filter-KbsList ""
    $lblKbDetail.Text = "Click any row to copy the KB number"
    $lblKbStatus.Text = ""
    $kbForm.Location = $form.Location
    $kbForm.Visible = $true
    $kbForm.Activate()
    $kbTimer.Stop()
    $kbTimer.Start()
})

$btnDrive.Add_Click({
    $timer.Stop()
    $form.Visible = $false
    Load-DrivesData
    $txtDriveSearch.Text = ""
    Filter-DrivesList ""
    $lblDriveDetail.Text = "Click any row to copy the UNC network path"
    $lblDriveStatus.Text = ""
    $driveForm.Location = $form.Location
    $driveForm.Visible = $true
    $driveForm.Activate()
    $driveTimer.Stop()
    $driveTimer.Start()
})

$btnPwd.Add_Click({
    $timer.Stop()
    $form.Visible = $false
    Generate-NewPassword
    $pwdForm.Location = $form.Location
    $pwdForm.Visible = $true
    $pwdForm.Activate()
})

# 7. Initial Data Load & Theme Application
Load-TemplatesData -force $true
Refresh-TemplateButtons
Update-Timezones
Apply-Theme $global:CurrentTheme

# 8. F8 Global Hotkey Event Handler
$receiver.add_OnHotkeyPressed({
    if ($pwdForm.Visible) {
        $pwdForm.Visible = $false
        Trim-ProcessMemory
        return
    }
    if ($driveForm.Visible) {
        $driveTimer.Stop()
        $driveForm.Visible = $false
        Trim-ProcessMemory
        return
    }
    if ($kbForm.Visible) {
        $kbTimer.Stop()
        $kbForm.Visible = $false
        Trim-ProcessMemory
        return
    }
    if ($xferForm.Visible) {
        $xferTimer.Stop()
        $xferForm.Visible = $false
        Trim-ProcessMemory
        return
    }
    if ($pingForm.Visible) {
        $pingTimer.Stop()
        $pingForm.Visible = $false
        Trim-ProcessMemory
        return
    }

    if ($form.Visible) {
        $timer.Stop()
        $form.Visible = $false
        Trim-ProcessMemory
    } else {
        if (Load-TemplatesData) {
            Refresh-TemplateButtons
        }
        Update-Timezones

        $mousePos = [System.Windows.Forms.Cursor]::Position
        $screen = [System.Windows.Forms.Screen]::FromPoint($mousePos).WorkingArea

        $targetX = $mousePos.X + 20
        $targetY = $mousePos.Y - 10

        if (($targetX + 160) -gt $screen.Right) {
            $targetX = $mousePos.X - 165
        }
        if (($targetY + 440) -gt $screen.Bottom) {
            $targetY = $screen.Bottom - 440
        }

        $form.Location = New-Object System.Drawing.Point($targetX, $targetY)
        $form.Visible = $true
        $form.Activate()
        $timer.Stop()
        $timer.Start()
    }
})

# 9. Register F8 Hotkey & Trim Working Set
$regSuccess = [SDTool.HotkeyReceiver]::RegisterHotKey($receiverHandle, 100, 0, [SDTool.HotkeyReceiver]::VK_F8)
if (-not $regSuccess) {
    [System.Windows.Forms.MessageBox]::Show(
        "Could not register the F8 shortcut.`n`nThis usually occurs when another PowerShell or SD Companion instance is still running in the background.`n`nPlease open Task Manager (Ctrl + Shift + Esc), end any 'powershell.exe' processes, and run 01-START.vbs again.",
        "SD Companion - F8 Shortcut Busy",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Warning
    )
    Exit-Application
}

Trim-ProcessMemory

# 10. Run WinForms Message Loop
[System.Windows.Forms.Application]::Run($receiver)
