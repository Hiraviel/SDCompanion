# ==============================================================================
# Module: ui/CommandsForm.ps1
# Purpose: Problem-grouped IT Support Command Catalog (1-click copy / 1-liner)
# ==============================================================================

function New-CommandsView {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][scriptblock]$OnReturn,
        [Parameter(Mandatory = $true)][scriptblock]$OnExit
    )

    $themes     = $script:Themes
    $cacheState = $script:CacheState

    $cmdForm = New-Object System.Windows.Forms.Form
    $cmdForm.Text = "Support Commands Catalog"
    $cmdForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $cmdForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $cmdForm.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
    $cmdForm.TopMost = $true
    $cmdForm.ShowInTaskbar = $false
    $cmdForm.Size = New-Object System.Drawing.Size(480, 440)
    $cmdForm.Padding = New-Object System.Windows.Forms.Padding(8)
    Enable-DoubleBuffering $cmdForm

    $cHeader = New-Object System.Windows.Forms.Label
    $cHeader.Text = "SUPPORT COMMANDS BY PROBLEM"
    $cHeader.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
    $cHeader.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
    $cHeader.Dock = [System.Windows.Forms.DockStyle]::Top
    $cHeader.Height = 22
    $cmdForm.Controls.Add($cHeader)
    Enable-FormDrag $cmdForm $cHeader
    Enable-FormDrag $cmdForm $cmdForm

    $txtSearch = New-Object System.Windows.Forms.TextBox
    $txtSearch.Location = New-Object System.Drawing.Point(10, 32)
    $txtSearch.Width = 460
    $txtSearch.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $txtSearch.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $cmdForm.Controls.Add($txtSearch)

    $lvProblems = New-Object System.Windows.Forms.ListView
    $lvProblems.Location = New-Object System.Drawing.Point(10, 60)
    $lvProblems.Size = New-Object System.Drawing.Size(460, 140)
    $lvProblems.View = [System.Windows.Forms.View]::Details
    $lvProblems.FullRowSelect = $true
    $lvProblems.GridLines = $true
    $lvProblems.HeaderStyle = [System.Windows.Forms.ColumnHeaderStyle]::Nonclickable
    $lvProblems.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $lvProblems.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
    Enable-DoubleBuffering $lvProblems
    [void]$lvProblems.Columns.Add("Problem / Category", 165)
    [void]$lvProblems.Columns.Add("Purpose / Function", 275)
    $cmdForm.Controls.Add($lvProblems)

    $lblCmdHint = New-Object System.Windows.Forms.Label
    $lblCmdHint.Text = "Select a problem above (click any command below to copy individually):"
    $lblCmdHint.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
    $lblCmdHint.Location = New-Object System.Drawing.Point(10, 206)
    $lblCmdHint.Size = New-Object System.Drawing.Size(460, 18)
    $cmdForm.Controls.Add($lblCmdHint)

    $lbCommands = New-Object System.Windows.Forms.ListBox
    $lbCommands.Location = New-Object System.Drawing.Point(10, 226)
    $lbCommands.Size = New-Object System.Drawing.Size(460, 118)
    $lbCommands.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $lbCommands.Font = New-Object System.Drawing.Font("Consolas", 8.5)
    $lbCommands.HorizontalScrollbar = $true
    $cmdForm.Controls.Add($lbCommands)

    $btnCopyOneLine = New-FlatButton -Text "COPY 1-LINE (&&)" -Width 122 -Height 28 `
        -Location (New-Object System.Drawing.Point(10, 354)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $btnCopyLines = New-FlatButton -Text "COPY LINES" -Width 92 -Height 28 `
        -Location (New-Object System.Drawing.Point(138, 354)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $btnEdit = New-FlatButton -Text "EDIT LIST" -Width 82 -Height 28 `
        -Location (New-Object System.Drawing.Point(236, 354)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
    $btnReturn = New-FlatButton -Text "< Return" -Width 74 -Height 28 `
        -Location (New-Object System.Drawing.Point(324, 354)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 8))
    $btnExit = New-FlatButton -Text "X Exit" -Width 66 -Height 28 `
        -Location (New-Object System.Drawing.Point(404, 354)) `
        -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

    $cmdForm.Controls.AddRange(@($btnCopyOneLine, $btnCopyLines, $btnEdit, $btnReturn, $btnExit))

    $lblStatus = New-Object System.Windows.Forms.Label
    $lblStatus.Text = ""
    $lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
    $lblStatus.Location = New-Object System.Drawing.Point(10, 392)
    $lblStatus.Size = New-Object System.Drawing.Size(460, 24)
    $lblStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $cmdForm.Controls.Add($lblStatus)

    $inactivityTimer = New-Object System.Windows.Forms.Timer
    $inactivityTimer.Interval = 12000

    $debounceTimer = New-Object System.Windows.Forms.Timer
    $debounceTimer.Interval = 110

    $view = @{
        Form           = $cmdForm
        Header         = $cHeader
        TxtSearch      = $txtSearch
        LvProblems     = $lvProblems
        LblHint        = $lblCmdHint
        LbCommands     = $lbCommands
        BtnCopyOneLine = $btnCopyOneLine
        BtnCopyLines   = $btnCopyLines
        BtnEdit        = $btnEdit
        BtnReturn      = $btnReturn
        BtnExit        = $btnExit
        LblStatus      = $lblStatus
        Timer          = $inactivityTimer
        DebounceTimer  = $debounceTimer
        DataItems      = @()
        SelectedBlock  = $null
    }

    $showBlockCommands = {
        param($block)
        $view.SelectedBlock = $block
        $view.LbCommands.BeginUpdate()
        try {
            $view.LbCommands.Items.Clear()
            if ($block -and $block.Commands) {
                foreach ($c in $block.Commands) {
                    [void]$view.LbCommands.Items.Add($c)
                }
                $view.LblHint.Text = "$($block.Category): $($block.Purpose)"
            } else {
                $view.LblHint.Text = "Select a problem above (click any command below to copy individually):"
            }
        } finally {
            $view.LbCommands.EndUpdate()
        }
    }.GetNewClosure()

    $refreshFilter = {
        param($queryText)
        $q = if ($queryText) { $queryText.Trim() } else { "" }
        $filtered = if (-not $q) {
            $view.DataItems
        } else {
            $cmp = [System.StringComparison]::OrdinalIgnoreCase
            $view.DataItems | Where-Object {
                ($_.Category.IndexOf($q, $cmp) -ge 0) -or
                ($_.Purpose.IndexOf($q, $cmp) -ge 0) -or
                ($_.OneLiner.IndexOf($q, $cmp) -ge 0)
            }
        }

        Set-FastListViewItems -ListView $view.LvProblems -Items $filtered -Builder {
            param($item)
            $lvItem = New-Object System.Windows.Forms.ListViewItem([string]$item.Category)
            [void]$lvItem.SubItems.Add([string]$item.Purpose)
            $lvItem.Tag = $item
            return $lvItem
        }

        if ($view.LvProblems.Items.Count -gt 0) {
            $view.LvProblems.Items[0].Selected = $true
        } else {
            & $showBlockCommands $null
        }
    }.GetNewClosure()

    $applyCurrentTheme = {
        $tName = Get-CurrentTheme
        $t = if ($themes.ContainsKey($tName)) { $themes[$tName] } else { $themes["Dark"] }
        $view.Form.BackColor           = $t.RightColBg
        $view.Header.ForeColor         = $t.TextSecondary
        $view.TxtSearch.BackColor      = $t.InputBg
        $view.TxtSearch.ForeColor      = $t.TextPrimary
        $view.LvProblems.BackColor     = $t.ConsoleBg
        $view.LvProblems.ForeColor     = $t.TextPrimary
        $view.LblHint.ForeColor        = $t.TextSecondary
        $view.LbCommands.BackColor     = $t.ConsoleBg
        $view.LbCommands.ForeColor     = $t.ConsoleFg
        $view.BtnCopyOneLine.BackColor = $t.BtnStartBg;  $view.BtnCopyOneLine.ForeColor = $t.BtnStartFg
        $view.BtnCopyLines.BackColor   = $t.BtnReturnBg; $view.BtnCopyLines.ForeColor   = $t.BtnReturnFg
        $view.BtnEdit.BackColor        = $t.BtnEditBg;   $view.BtnEdit.ForeColor        = $t.BtnEditFg
        $view.BtnReturn.BackColor      = $t.BtnReturnBg; $view.BtnReturn.ForeColor      = $t.BtnReturnFg
        $view.BtnExit.BackColor        = $t.BtnExitBg;   $view.BtnExit.ForeColor        = $t.BtnExitFg
        $view.LblStatus.ForeColor      = $t.StatusOk
    }.GetNewClosure()

    $debounceTimer.Add_Tick({
        $view.DebounceTimer.Stop()
        & $refreshFilter $view.TxtSearch.Text
    }.GetNewClosure())

    $inactivityTimer.Add_Tick({
        $view.Timer.Stop()
        if (Get-IsTestMode) { return }
        $view.DebounceTimer.Stop()
        $view.Form.Visible = $false
        Trim-ProcessMemory
    }.GetNewClosure())

    $txtSearch.Add_TextChanged({
        $view.DebounceTimer.Stop()
        $view.DebounceTimer.Start()
        $view.Timer.Stop()
        $view.Timer.Start()
    }.GetNewClosure())

    $txtSearch.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Down -and $view.LvProblems.Items.Count -gt 0) {
            $e.SuppressKeyPress = $true
            $view.LvProblems.Focus()
        } elseif ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter -and $view.SelectedBlock) {
            $e.SuppressKeyPress = $true
            if (Set-SafeClipboardText $view.SelectedBlock.OneLiner) {
                [SDTool.ClipboardHistory]::Add("CMD", $view.SelectedBlock.OneLiner, $null, $false)
                $view.LblStatus.Text = "Copied 1-line sequence to clipboard!"
            }
        }
    }.GetNewClosure())

    $lvProblems.Add_SelectedIndexChanged({
        if ($view.LvProblems.SelectedItems.Count -gt 0) {
            & $showBlockCommands $view.LvProblems.SelectedItems[0].Tag
            $view.Timer.Stop()
            $view.Timer.Start()
        }
    }.GetNewClosure())

    $lbCommands.Add_SelectedIndexChanged({
        if ($view.LbCommands.SelectedItem) {
            $cmdText = [string]$view.LbCommands.SelectedItem
            if (Set-SafeClipboardText $cmdText) {
                [SDTool.ClipboardHistory]::Add("CMD", $cmdText, $null, $false)
                $view.LblStatus.Text = "Copied single command to clipboard!"
                $view.Timer.Stop()
                $view.Timer.Start()
            }
        }
    }.GetNewClosure())

    $btnCopyOneLine.Add_Click({
        if ($view.SelectedBlock -and (Set-SafeClipboardText $view.SelectedBlock.OneLiner)) {
            [SDTool.ClipboardHistory]::Add("CMD", $view.SelectedBlock.OneLiner, $null, $false)
            $view.LblStatus.Text = "Copied 1-line sequence (&&)!"
            $view.Timer.Stop(); $view.Timer.Start()
        }
    }.GetNewClosure())

    $btnCopyLines.Add_Click({
        if ($view.SelectedBlock -and (Set-ClipboardSingleSpaced $view.SelectedBlock.Commands)) {
            $joined = $view.SelectedBlock.Commands -join "`r`n"
            [SDTool.ClipboardHistory]::Add("CMD", $joined, $view.SelectedBlock.Commands, $true)
            $view.LblStatus.Text = "Copied multi-line commands!"
            $view.Timer.Stop(); $view.Timer.Start()
        }
    }.GetNewClosure())

    $btnEdit.Add_Click({
        $view.Timer.Stop()
        $view.DebounceTimer.Stop()
        $view.Form.Visible = $false
        [void](Open-SafeTextEditor -BaseDir $BaseDir -FilePath $cacheState.CommandsFile -DefaultContent "# [Problem | Description]`r`nipconfig /flushdns`r`n")
        Trim-ProcessMemory
    }.GetNewClosure())

    $btnReturn.Add_Click({
        $view.Timer.Stop()
        $view.DebounceTimer.Stop()
        $view.Form.Visible = $false
        & $OnReturn
    }.GetNewClosure())

    $btnExit.Add_Click($OnExit)

    $cmdForm.KeyPreview = $true
    $cmdForm.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
            $view.Timer.Stop()
            $view.DebounceTimer.Stop()
            $view.Form.Visible = $false
            Trim-ProcessMemory
        }
    }.GetNewClosure())

    $view.OpenAt = {
        param([System.Drawing.Point]$Location)
        $loaded = @(Load-CommandsData)
        $view.DataItems = if ($loaded) { $loaded } else { @() }
        & $applyCurrentTheme
        $view.DebounceTimer.Stop()
        $view.TxtSearch.Text = ""
        & $refreshFilter ""
        $view.LblStatus.Text = ""
        $view.Form.Location = Get-ClampedScreenLocation -DesiredLocation $Location -FormSize $view.Form.Size
        $view.Form.Visible = $true
        $view.Form.Activate()
        $view.TxtSearch.Focus()
        $view.Timer.Stop()
        $view.Timer.Start()
    }.GetNewClosure()

    $script:CommandsView = $view
    return $view
}
