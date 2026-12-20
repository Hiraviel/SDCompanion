# ==============================================================================
# Module: ui/PasswordForm.ps1
# Purpose: Unbiased CSPRNG Password Generator with ICAO/NATO phonetic & auto-wipe
# ==============================================================================

function New-PasswordView {
    param(
        [Parameter(Mandatory = $true)][scriptblock]$OnReturn,
        [Parameter(Mandatory = $true)][scriptblock]$OnExit
    )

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

    $pwdHeader = New-Object System.Windows.Forms.Label
    $pwdHeader.Text = "PASSWORD GENERATOR (CSPRNG)"
    $pwdHeader.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $pwdHeader.ForeColor = [System.Drawing.Color]::FromArgb(244, 114, 182)
    $pwdHeader.Dock = [System.Windows.Forms.DockStyle]::Top
    $pwdHeader.Height = 24
    $pwdForm.Controls.Add($pwdHeader)
    Enable-FormDrag $pwdForm $pwdHeader
    Enable-FormDrag $pwdForm $pwdForm

    $lblLength = New-Object System.Windows.Forms.Label
    $lblLength.Text = "Base Length:"
    $lblLength.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
    $lblLength.Location = New-Object System.Drawing.Point(12, 36)
    $lblLength.Size = New-Object System.Drawing.Size(95, 22)

    $numLength = New-Object System.Windows.Forms.NumericUpDown
    $numLength.Location = New-Object System.Drawing.Point(112, 34)
    $numLength.Width = 55
    $numLength.Minimum = 11
    $numLength.Maximum = 30
    $numLength.Value = 11
    $numLength.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $numLength.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)

    $lblTotalInfo = New-Object System.Windows.Forms.Label
    $lblTotalInfo.Text = "(Total: 12 chars [11 + 1 special])"
    $lblTotalInfo.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
    $lblTotalInfo.Location = New-Object System.Drawing.Point(175, 36)
    $lblTotalInfo.Size = New-Object System.Drawing.Size(250, 22)

    $lblPwdHint = New-Object System.Windows.Forms.Label
    $lblPwdHint.Text = "Click password box to copy (auto-clears clipboard in 60s):"
    $lblPwdHint.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $lblPwdHint.Location = New-Object System.Drawing.Point(12, 64)
    $lblPwdHint.Size = New-Object System.Drawing.Size(416, 16)

    $txtPassword = New-Object System.Windows.Forms.TextBox
    $txtPassword.Location = New-Object System.Drawing.Point(12, 82)
    $txtPassword.Size = New-Object System.Drawing.Size(416, 36)
    $txtPassword.ReadOnly = $true
    $txtPassword.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center
    $txtPassword.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $txtPassword.Font = New-Object System.Drawing.Font("Consolas", 14, [System.Drawing.FontStyle]::Bold)
    $txtPassword.Cursor = [System.Windows.Forms.Cursors]::Hand

    $lblPhonetic = New-Object System.Windows.Forms.Label
    $lblPhonetic.Text = "Phonetic Spelling (ICAO / NATO):"
    $lblPhonetic.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
    $lblPhonetic.Location = New-Object System.Drawing.Point(12, 126)
    $lblPhonetic.Size = New-Object System.Drawing.Size(210, 22)

    $btnFontDown = New-FlatButton -Text "A-" -Width 32 -Height 22 `
        -Location (New-Object System.Drawing.Point(230, 124)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    $lblFontSize = New-Object System.Windows.Forms.Label
    $lblFontSize.Text = "11pt"
    $lblFontSize.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $lblFontSize.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $lblFontSize.Location = New-Object System.Drawing.Point(264, 124)
    $lblFontSize.Size = New-Object System.Drawing.Size(34, 22)

    $btnFontUp = New-FlatButton -Text "A+" -Width 32 -Height 22 `
        -Location (New-Object System.Drawing.Point(300, 124)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    $btnViewMode = New-FlatButton -Text "Mode: List" -Width 88 -Height 22 `
        -Location (New-Object System.Drawing.Point(340, 124)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    $txtPhonetic = New-Object System.Windows.Forms.TextBox
    $txtPhonetic.Location = New-Object System.Drawing.Point(12, 150)
    $txtPhonetic.Size = New-Object System.Drawing.Size(416, 190)
    $txtPhonetic.Multiline = $true
    $txtPhonetic.ReadOnly = $true
    $txtPhonetic.ScrollBars = [System.Windows.Forms.ScrollBars]::Vertical
    $txtPhonetic.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $txtPhonetic.Font = New-Object System.Drawing.Font("Consolas", 11.0)

    $btnRegen = New-FlatButton -Text "REGENERATE" -Width 140 -Height 30 `
        -Location (New-Object System.Drawing.Point(12, 350)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold))
    $btnReturn = New-FlatButton -Text "< Return" -Width 130 -Height 30 `
        -Location (New-Object System.Drawing.Point(158, 350)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 9))
    $btnExit = New-FlatButton -Text "X Exit" -Width 134 -Height 30 `
        -Location (New-Object System.Drawing.Point(294, 350)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold))

    $lblStatus = New-Object System.Windows.Forms.Label
    $lblStatus.Text = ""
    $lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
    $lblStatus.Location = New-Object System.Drawing.Point(12, 390)
    $lblStatus.Size = New-Object System.Drawing.Size(416, 32)
    $lblStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter

    $pwdForm.Controls.AddRange(@(
        $lblLength, $numLength, $lblTotalInfo, $lblPwdHint, $txtPassword,
        $lblPhonetic, $btnFontDown, $lblFontSize, $btnFontUp, $btnViewMode,
        $txtPhonetic, $btnRegen, $btnReturn, $btnExit, $lblStatus
    ))

    $clipWipeTimer = New-Object System.Windows.Forms.Timer
    $clipWipeTimer.Interval = 60000

    $view = @{
        Form          = $pwdForm
        Header        = $pwdHeader
        LblLength     = $lblLength
        NumLength     = $numLength
        LblTotalInfo  = $lblTotalInfo
        LblPwdHint    = $lblPwdHint
        TxtPassword   = $txtPassword
        LblPhonetic   = $lblPhonetic
        BtnFontDown   = $btnFontDown
        LblFontSize   = $lblFontSize
        BtnFontUp     = $btnFontUp
        BtnViewMode   = $btnViewMode
        TxtPhonetic   = $txtPhonetic
        BtnRegen      = $btnRegen
        BtnReturn     = $btnReturn
        BtnExit       = $btnExit
        LblStatus     = $lblStatus
        ClipWipeTimer = $clipWipeTimer
        FontSize      = 11.0
        Multiline     = $true
        LastCopiedPwd = $null
    }

    $refreshPhonetic = {
        if (-not [string]::IsNullOrEmpty($view.TxtPassword.Text)) {
            $view.TxtPhonetic.Text = [SDTool.PasswordGenerator]::GetPhoneticBreakdown($view.TxtPassword.Text, $view.Multiline)
        }
    }.GetNewClosure()

    $generateNew = {
        $baseLen = [int]$view.NumLength.Value
        $view.LblTotalInfo.Text = "(Total: $($baseLen + 1) chars [$baseLen + 1 special])"
        $view.TxtPassword.Text = [SDTool.PasswordGenerator]::Generate($baseLen)
        & $refreshPhonetic
        $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(148, 163, 184)
        $view.LblStatus.Text = "Click password box to copy"
    }.GetNewClosure()

    $clearSensitiveDisplay = {
        $view.TxtPassword.Text = ""
        $view.TxtPhonetic.Text = ""
    }.GetNewClosure()

    $clearClipboardIfOwned = {
        $view.ClipWipeTimer.Stop()
        if ($view.LastCopiedPwd) {
            [void](Clear-ClipboardIfMatches -ExpectedText $view.LastCopiedPwd)
            $view.LastCopiedPwd = $null
        }
    }.GetNewClosure()

    $clipWipeTimer.Add_Tick({
        $view.ClipWipeTimer.Stop()
        if ($view.LastCopiedPwd) {
            if (Clear-ClipboardIfMatches -ExpectedText $view.LastCopiedPwd) {
                $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(148, 163, 184)
                $view.LblStatus.Text = "Clipboard auto-cleared for security"
            }
            $view.LastCopiedPwd = $null
        }
    }.GetNewClosure())

    $numLength.Add_ValueChanged($generateNew)
    $btnRegen.Add_Click($generateNew)

    $txtPassword.Add_Click({
        if (-not [string]::IsNullOrEmpty($view.TxtPassword.Text)) {
            if (Set-SafeClipboardText $view.TxtPassword.Text) {
                $view.LastCopiedPwd = $view.TxtPassword.Text
                $view.ClipWipeTimer.Stop()
                $view.ClipWipeTimer.Start()
                $view.LblStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
                $view.LblStatus.Text = "Password copied! (auto-clears in 60s)"
            }
        }
    }.GetNewClosure())

    $setPhoneticFontSize = {
        param([float]$newSize)
        $oldFont = $view.TxtPhonetic.Font
        $view.FontSize = $newSize
        $view.TxtPhonetic.Font = New-Object System.Drawing.Font("Consolas", $newSize)
        if ($oldFont) { $oldFont.Dispose() }
        $view.LblFontSize.Text = "$([int]$newSize)pt"
    }.GetNewClosure()

    $btnFontUp.Add_Click({
        if ($view.FontSize -lt 18.0) { & $setPhoneticFontSize ($view.FontSize + 1.0) }
    }.GetNewClosure())

    $btnFontDown.Add_Click({
        if ($view.FontSize -gt 8.0) { & $setPhoneticFontSize ($view.FontSize - 1.0) }
    }.GetNewClosure())

    $btnViewMode.Add_Click({
        $view.Multiline = -not $view.Multiline
        $view.BtnViewMode.Text = if ($view.Multiline) { "Mode: List" } else { "Mode: Line" }
        & $refreshPhonetic
    }.GetNewClosure())

    $btnReturn.Add_Click({
        $view.Form.Visible = $false
        & $clearSensitiveDisplay
        & $OnReturn
    }.GetNewClosure())

    $btnExit.Add_Click({
        & $clearSensitiveDisplay
        & $clearClipboardIfOwned
        & $OnExit
    }.GetNewClosure())

    $pwdForm.KeyPreview = $true
    $pwdForm.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
            $view.Form.Visible = $false
            & $clearSensitiveDisplay
            Trim-ProcessMemory
        }
    }.GetNewClosure())

    $view.GenerateNew = $generateNew
    $view.ClearSensitiveDisplay = $clearSensitiveDisplay
    $view.ClearClipboardIfOwned = $clearClipboardIfOwned
    $script:PwdView = $view
    return $view
}
