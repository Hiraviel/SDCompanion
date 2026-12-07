# ==============================================================================
# Module: ui/PasswordForm.ps1
# Purpose: Military-grade CSPRNG Password Generator with adjustable ICAO/NATO font
# ==============================================================================

$pwdForm = New-Object System.Windows.Forms.Form
$pwdForm.Text = "Password Generator"
$pwdForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$pwdForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$pwdForm.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
$pwdForm.TopMost = $true
$pwdForm.ShowInTaskbar = $false
$pwdForm.Size = New-Object System.Drawing.Size(440, 470)
$pwdForm.Padding = New-Object System.Windows.Forms.Padding(10)
Enable-DoubleBuffering $pwdForm

# Draggable Title Header
$pwdHeader = New-Object System.Windows.Forms.Label
$pwdHeader.Text = "PASSWORD GENERATOR (CSPRNG)"
$pwdHeader.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$pwdHeader.ForeColor = [System.Drawing.Color]::FromArgb(244, 114, 182)
$pwdHeader.Dock = [System.Windows.Forms.DockStyle]::Top
$pwdHeader.Height = 24
$pwdForm.Controls.Add($pwdHeader)

# Enable window dragging
Enable-FormDrag $pwdForm $pwdHeader
Enable-FormDrag $pwdForm $pwdForm

# --- 1. Base Length Selector ---
$lblLength = New-Object System.Windows.Forms.Label
$lblLength.Text = "Base Length:"
$lblLength.ForeColor = [System.Drawing.Color]::FromArgb(226, 232, 240)
$lblLength.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$lblLength.Location = New-Object System.Drawing.Point(12, 36)
$lblLength.Size = New-Object System.Drawing.Size(95, 22)
$pwdForm.Controls.Add($lblLength)

$numLength = New-Object System.Windows.Forms.NumericUpDown
$numLength.Location = New-Object System.Drawing.Point(112, 34)
$numLength.Width = 55
$numLength.Minimum = 11
$numLength.Maximum = 30
$numLength.Value = 11
$numLength.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$numLength.ForeColor = [System.Drawing.Color]::White
$numLength.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$numLength.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$pwdForm.Controls.Add($numLength)

$lblTotalInfo = New-Object System.Windows.Forms.Label
$lblTotalInfo.Text = "(Total: 12 chars [11 + 1 special])"
$lblTotalInfo.ForeColor = [System.Drawing.Color]::FromArgb(148, 163, 184)
$lblTotalInfo.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$lblTotalInfo.Location = New-Object System.Drawing.Point(175, 36)
$lblTotalInfo.Size = New-Object System.Drawing.Size(250, 22)
$pwdForm.Controls.Add($lblTotalInfo)

function Update-LengthInfo {
    $baseLen = [int]$numLength.Value
    $totalLen = $baseLen + 1
    $lblTotalInfo.Text = "(Total: $totalLen chars [$baseLen + 1 special])"
}

# --- 2. Generated Password Field ---
$lblPwdHint = New-Object System.Windows.Forms.Label
$lblPwdHint.Text = "Click password box to copy:"
$lblPwdHint.ForeColor = [System.Drawing.Color]::FromArgb(148, 163, 184)
$lblPwdHint.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$lblPwdHint.Location = New-Object System.Drawing.Point(12, 64)
$lblPwdHint.Size = New-Object System.Drawing.Size(416, 16)
$pwdForm.Controls.Add($lblPwdHint)

$txtPassword = New-Object System.Windows.Forms.TextBox
$txtPassword.Location = New-Object System.Drawing.Point(12, 82)
$txtPassword.Size = New-Object System.Drawing.Size(416, 36)
$txtPassword.ReadOnly = $true
$txtPassword.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center
$txtPassword.BackColor = [System.Drawing.Color]::FromArgb(2, 6, 23)
$txtPassword.ForeColor = [System.Drawing.Color]::FromArgb(250, 204, 21)
$txtPassword.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtPassword.Font = New-Object System.Drawing.Font("Consolas", 14, [System.Drawing.FontStyle]::Bold)
$txtPassword.Cursor = [System.Windows.Forms.Cursors]::Hand
$pwdForm.Controls.Add($txtPassword)

# --- 3. Phonetic Dictation & Font Zoom Toolbar ---
$lblPhonetic = New-Object System.Windows.Forms.Label
$lblPhonetic.Text = "Phonetic Spelling (ICAO / NATO):"
$lblPhonetic.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
$lblPhonetic.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$lblPhonetic.Location = New-Object System.Drawing.Point(12, 126)
$lblPhonetic.Size = New-Object System.Drawing.Size(210, 22)
$pwdForm.Controls.Add($lblPhonetic)

# Font Zoom Controls
$global:PhoneticFontSize = 11.0
$global:PhoneticMultiline = $true

$btnFontDown = New-Object System.Windows.Forms.Button
$btnFontDown.Text = "A-"
$btnFontDown.Location = New-Object System.Drawing.Point(230, 124)
$btnFontDown.Size = New-Object System.Drawing.Size(32, 22)
$btnFontDown.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnFontDown.FlatAppearance.BorderSize = 0
$btnFontDown.BackColor = [System.Drawing.Color]::FromArgb(51, 65, 85)
$btnFontDown.ForeColor = [System.Drawing.Color]::White
$btnFontDown.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnFontDown.Cursor = [System.Windows.Forms.Cursors]::Hand
$pwdForm.Controls.Add($btnFontDown)

$lblFontSizeDisplay = New-Object System.Windows.Forms.Label
$lblFontSizeDisplay.Text = "11pt"
$lblFontSizeDisplay.ForeColor = [System.Drawing.Color]::FromArgb(226, 232, 240)
$lblFontSizeDisplay.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$lblFontSizeDisplay.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$lblFontSizeDisplay.Location = New-Object System.Drawing.Point(264, 124)
$lblFontSizeDisplay.Size = New-Object System.Drawing.Size(34, 22)
$pwdForm.Controls.Add($lblFontSizeDisplay)

$btnFontUp = New-Object System.Windows.Forms.Button
$btnFontUp.Text = "A+"
$btnFontUp.Location = New-Object System.Drawing.Point(300, 124)
$btnFontUp.Size = New-Object System.Drawing.Size(32, 22)
$btnFontUp.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnFontUp.FlatAppearance.BorderSize = 0
$btnFontUp.BackColor = [System.Drawing.Color]::FromArgb(51, 65, 85)
$btnFontUp.ForeColor = [System.Drawing.Color]::White
$btnFontUp.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnFontUp.Cursor = [System.Windows.Forms.Cursors]::Hand
$pwdForm.Controls.Add($btnFontUp)

$btnViewMode = New-Object System.Windows.Forms.Button
$btnViewMode.Text = "List"
$btnViewMode.Location = New-Object System.Drawing.Point(340, 124)
$btnViewMode.Size = New-Object System.Drawing.Size(88, 22)
$btnViewMode.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnViewMode.FlatAppearance.BorderSize = 0
$btnViewMode.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$btnViewMode.ForeColor = [System.Drawing.Color]::FromArgb(250, 204, 21)
$btnViewMode.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnViewMode.Cursor = [System.Windows.Forms.Cursors]::Hand
$pwdForm.Controls.Add($btnViewMode)

# --- 4. Phonetic Dictation Output Box ---
$txtPhonetic = New-Object System.Windows.Forms.TextBox
$txtPhonetic.Location = New-Object System.Drawing.Point(12, 150)
$txtPhonetic.Size = New-Object System.Drawing.Size(416, 190)
$txtPhonetic.Multiline = $true
$txtPhonetic.ReadOnly = $true
$txtPhonetic.ScrollBars = [System.Windows.Forms.ScrollBars]::Vertical
$txtPhonetic.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$txtPhonetic.ForeColor = [System.Drawing.Color]::FromArgb(241, 245, 249)
$txtPhonetic.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtPhonetic.Font = New-Object System.Drawing.Font("Consolas", $global:PhoneticFontSize)
$pwdForm.Controls.Add($txtPhonetic)

# --- 5. Action Buttons ---
$btnRegen = New-Object System.Windows.Forms.Button
$btnRegen.Text = "REGENERATE"
$btnRegen.Location = New-Object System.Drawing.Point(12, 350)
$btnRegen.Size = New-Object System.Drawing.Size(140, 30)
$btnRegen.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnRegen.FlatAppearance.BorderSize = 0
$btnRegen.BackColor = [System.Drawing.Color]::FromArgb(217, 119, 6)
$btnRegen.ForeColor = [System.Drawing.Color]::White
$btnRegen.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$btnRegen.Cursor = [System.Windows.Forms.Cursors]::Hand
$pwdForm.Controls.Add($btnRegen)

$btnPwdReturn = New-Object System.Windows.Forms.Button
$btnPwdReturn.Text = "< Return"
$btnPwdReturn.Location = New-Object System.Drawing.Point(158, 350)
$btnPwdReturn.Size = New-Object System.Drawing.Size(130, 30)
$btnPwdReturn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnPwdReturn.FlatAppearance.BorderSize = 0
$btnPwdReturn.BackColor = [System.Drawing.Color]::FromArgb(71, 85, 105)
$btnPwdReturn.ForeColor = [System.Drawing.Color]::White
$btnPwdReturn.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$btnPwdReturn.Cursor = [System.Windows.Forms.Cursors]::Hand
$pwdForm.Controls.Add($btnPwdReturn)

$btnPwdExit = New-Object System.Windows.Forms.Button
$btnPwdExit.Text = "X Exit"
$btnPwdExit.Location = New-Object System.Drawing.Point(294, 350)
$btnPwdExit.Size = New-Object System.Drawing.Size(134, 30)
$btnPwdExit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnPwdExit.FlatAppearance.BorderSize = 0
$btnPwdExit.BackColor = [System.Drawing.Color]::FromArgb(185, 28, 28)
$btnPwdExit.ForeColor = [System.Drawing.Color]::White
$btnPwdExit.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnPwdExit.Cursor = [System.Windows.Forms.Cursors]::Hand
$pwdForm.Controls.Add($btnPwdExit)

# --- 6. Status Label ---
$lblPwdStatus = New-Object System.Windows.Forms.Label
$lblPwdStatus.Text = ""
$lblPwdStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
$lblPwdStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$lblPwdStatus.Location = New-Object System.Drawing.Point(12, 390)
$lblPwdStatus.Size = New-Object System.Drawing.Size(416, 32)
$lblPwdStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$pwdForm.Controls.Add($lblPwdStatus)

function Refresh-PhoneticDisplay {
    if (-not [string]::IsNullOrEmpty($txtPassword.Text)) {
        $txtPhonetic.Text = [SDTool.PasswordGenerator]::GetPhoneticBreakdown($txtPassword.Text, $global:PhoneticMultiline)
    }
}

function Generate-NewPassword {
    $baseLen = [int]$numLength.Value
    $pwd = [SDTool.PasswordGenerator]::Generate($baseLen)
    $txtPassword.Text = $pwd
    Refresh-PhoneticDisplay
    $lblPwdStatus.ForeColor = [System.Drawing.Color]::FromArgb(148, 163, 184)
    $lblPwdStatus.Text = "Click password box to copy"
}

function Copy-PasswordToClipboard {
    if (-not [string]::IsNullOrEmpty($txtPassword.Text)) {
        Set-SafeClipboardText $txtPassword.Text
        $lblPwdStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
        $lblPwdStatus.Text = "Password copied to clipboard!"
    }
}

$numLength.Add_ValueChanged({
    Update-LengthInfo
    Generate-NewPassword
})

$btnRegen.Add_Click({
    Generate-NewPassword
})

$txtPassword.Add_Click({
    Copy-PasswordToClipboard
})

$btnFontUp.Add_Click({
    if ($global:PhoneticFontSize -lt 18.0) {
        $global:PhoneticFontSize += 1.0
        $txtPhonetic.Font = New-Object System.Drawing.Font("Consolas", $global:PhoneticFontSize)
        $lblFontSizeDisplay.Text = "$([int]$global:PhoneticFontSize)pt"
    }
})

$btnFontDown.Add_Click({
    if ($global:PhoneticFontSize -gt 8.0) {
        $global:PhoneticFontSize -= 1.0
        $txtPhonetic.Font = New-Object System.Drawing.Font("Consolas", $global:PhoneticFontSize)
        $lblFontSizeDisplay.Text = "$([int]$global:PhoneticFontSize)pt"
    }
})

$btnViewMode.Add_Click({
    $global:PhoneticMultiline = -not $global:PhoneticMultiline
    if ($global:PhoneticMultiline) {
        $btnViewMode.Text = "Mode: List"
    } else {
        $btnViewMode.Text = "Mode: Line"
    }
    Refresh-PhoneticDisplay
})

$btnPwdReturn.Add_Click({
    $pwdForm.Visible = $false
    $form.Visible = $true
    $form.Activate()
    $timer.Stop()
    $timer.Start()
})

$pwdForm.KeyPreview = $true
$pwdForm.Add_KeyDown({
    param($s, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
        $pwdForm.Visible = $false
        Trim-ProcessMemory
    }
})
