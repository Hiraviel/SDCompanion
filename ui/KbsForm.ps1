# ==============================================================================
# Module: ui/KbsForm.ps1
# Purpose: Top Knowledge Base Articles quick lookup with instant filtering
# ==============================================================================

$kbForm = New-Object System.Windows.Forms.Form
$kbForm.Text = "Knowledge Base Quick Lookup"
$kbForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$kbForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$kbForm.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
$kbForm.TopMost = $true
$kbForm.ShowInTaskbar = $false
$kbForm.Size = New-Object System.Drawing.Size(420, 390)
$kbForm.Padding = New-Object System.Windows.Forms.Padding(8)
Enable-DoubleBuffering $kbForm

$kbHeader = New-Object System.Windows.Forms.Label
$kbHeader.Text = "TOP KNOWLEDGE BASE ARTICLES"
$kbHeader.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$kbHeader.ForeColor = [System.Drawing.Color]::FromArgb(52, 211, 153)
$kbHeader.Dock = [System.Windows.Forms.DockStyle]::Top
$kbHeader.Height = 22
$kbForm.Controls.Add($kbHeader)
Enable-FormDrag $kbForm $kbHeader
Enable-FormDrag $kbForm $kbForm

$txtKbSearch = New-Object System.Windows.Forms.TextBox
$txtKbSearch.Location = New-Object System.Drawing.Point(10, 32)
$txtKbSearch.Width = 400
$txtKbSearch.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$txtKbSearch.ForeColor = [System.Drawing.Color]::White
$txtKbSearch.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtKbSearch.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$kbForm.Controls.Add($txtKbSearch)

$lvKbs = New-Object System.Windows.Forms.ListView
$lvKbs.Location = New-Object System.Drawing.Point(10, 60)
$lvKbs.Size = New-Object System.Drawing.Size(400, 205)
$lvKbs.View = [System.Windows.Forms.View]::Details
$lvKbs.FullRowSelect = $true
$lvKbs.GridLines = $true
$lvKbs.HeaderStyle = [System.Windows.Forms.ColumnHeaderStyle]::Nonclickable
$lvKbs.BackColor = [System.Drawing.Color]::FromArgb(2, 6, 23)
$lvKbs.ForeColor = [System.Drawing.Color]::White
$lvKbs.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$lvKbs.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
Enable-DoubleBuffering $lvKbs

[void]$lvKbs.Columns.Add("KB Article", 110)
[void]$lvKbs.Columns.Add("Topic / Description", 280)
$kbForm.Controls.Add($lvKbs)

$lblKbDetail = New-Object System.Windows.Forms.Label
$lblKbDetail.Text = "Click any row to copy the KB number"
$lblKbDetail.ForeColor = [System.Drawing.Color]::FromArgb(52, 211, 153)
$lblKbDetail.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblKbDetail.Location = New-Object System.Drawing.Point(10, 270)
$lblKbDetail.Size = New-Object System.Drawing.Size(400, 32)
$kbForm.Controls.Add($lblKbDetail)

$btnKbReturn = New-Object System.Windows.Forms.Button
$btnKbReturn.Text = "< Return"
$btnKbReturn.Location = New-Object System.Drawing.Point(10, 310)
$btnKbReturn.Size = New-Object System.Drawing.Size(120, 28)
$btnKbReturn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnKbReturn.FlatAppearance.BorderSize = 0
$btnKbReturn.BackColor = [System.Drawing.Color]::FromArgb(71, 85, 105)
$btnKbReturn.ForeColor = [System.Drawing.Color]::White
$btnKbReturn.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$btnKbReturn.Cursor = [System.Windows.Forms.Cursors]::Hand
$kbForm.Controls.Add($btnKbReturn)

$btnKbEdit = New-Object System.Windows.Forms.Button
$btnKbEdit.Text = "EDIT LIST"
$btnKbEdit.Location = New-Object System.Drawing.Point(145, 310)
$btnKbEdit.Size = New-Object System.Drawing.Size(130, 28)
$btnKbEdit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnKbEdit.FlatAppearance.BorderSize = 0
$btnKbEdit.BackColor = [System.Drawing.Color]::FromArgb(217, 119, 6)
$btnKbEdit.ForeColor = [System.Drawing.Color]::White
$btnKbEdit.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnKbEdit.Cursor = [System.Windows.Forms.Cursors]::Hand
$kbForm.Controls.Add($btnKbEdit)

$btnKbExit = New-Object System.Windows.Forms.Button
$btnKbExit.Text = "X Exit"
$btnKbExit.Location = New-Object System.Drawing.Point(290, 310)
$btnKbExit.Size = New-Object System.Drawing.Size(120, 28)
$btnKbExit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnKbExit.FlatAppearance.BorderSize = 0
$btnKbExit.BackColor = [System.Drawing.Color]::FromArgb(185, 28, 28)
$btnKbExit.ForeColor = [System.Drawing.Color]::White
$btnKbExit.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnKbExit.Cursor = [System.Windows.Forms.Cursors]::Hand
$kbForm.Controls.Add($btnKbExit)

$lblKbStatus = New-Object System.Windows.Forms.Label
$lblKbStatus.Text = ""
$lblKbStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
$lblKbStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblKbStatus.Location = New-Object System.Drawing.Point(10, 348)
$lblKbStatus.Size = New-Object System.Drawing.Size(400, 22)
$lblKbStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$kbForm.Controls.Add($lblKbStatus)

$kbTimer = New-Object System.Windows.Forms.Timer
$kbTimer.Interval = 10000
$kbTimer.Add_Tick({
    $kbTimer.Stop()
    $kbForm.Visible = $false
    Trim-ProcessMemory
})

function Filter-KbsList($query) {
    $q = if ($query) { $query.Trim().ToLower() } else { "" }
    $filtered = if (-not $q) {
        $global:KbsList
    } else {
        $global:KbsList | Where-Object {
            $_.KbNumber.ToLower().Contains($q) -or $_.Desc.ToLower().Contains($q)
        }
    }

    Set-FastListViewItems $lvKbs $filtered {
        param($item)
        $lvItem = New-Object System.Windows.Forms.ListViewItem($item.KbNumber)
        [void]$lvItem.SubItems.Add($item.Desc)
        $lvItem.Tag = $item
        return $lvItem
    }
}

$txtKbSearch.Add_TextChanged({ Filter-KbsList $txtKbSearch.Text })

$lvKbs.Add_SelectedIndexChanged({
    if ($lvKbs.SelectedItems.Count -gt 0) {
        $item = $lvKbs.SelectedItems[0].Tag
        Set-SafeClipboardText $item.KbNumber
        $lblKbDetail.Text = "$($item.KbNumber) -> $($item.Desc)"
        $lblKbStatus.Text = "Copied KB number to clipboard!"
        $kbTimer.Stop()
        $kbTimer.Start()
    }
})

$btnKbReturn.Add_Click({
    $kbTimer.Stop()
    $kbForm.Visible = $false
    $form.Visible = $true
    $form.Activate()
    $timer.Stop()
    $timer.Start()
})

$btnKbEdit.Add_Click({
    $kbTimer.Stop()
    $kbForm.Visible = $false
    [System.Diagnostics.Process]::Start("notepad.exe", $global:kbsFile)
    Trim-ProcessMemory
})

$kbForm.KeyPreview = $true
$kbForm.Add_KeyDown({
    param($s, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
        $kbTimer.Stop()
        $kbForm.Visible = $false
        Trim-ProcessMemory
    }
})
