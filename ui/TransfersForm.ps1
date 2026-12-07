# ==============================================================================
# Module: ui/TransfersForm.ps1
# Purpose: Transfers Directory Window with instant search and quick-copy
# ==============================================================================

$xferForm = New-Object System.Windows.Forms.Form
$xferForm.Text = "Transfers Directory"
$xferForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$xferForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$xferForm.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
$xferForm.TopMost = $true
$xferForm.ShowInTaskbar = $false
$xferForm.Size = New-Object System.Drawing.Size(360, 390)
$xferForm.Padding = New-Object System.Windows.Forms.Padding(8)
Enable-DoubleBuffering $xferForm

$xHeader = New-Object System.Windows.Forms.Label
$xHeader.Text = "TRANSFER DIRECTORY (KB0015053)"
$xHeader.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$xHeader.ForeColor = [System.Drawing.Color]::FromArgb(167, 139, 250)
$xHeader.Dock = [System.Windows.Forms.DockStyle]::Top
$xHeader.Height = 22
$xferForm.Controls.Add($xHeader)
Enable-FormDrag $xferForm $xHeader
Enable-FormDrag $xferForm $xferForm

$txtSearch = New-Object System.Windows.Forms.TextBox
$txtSearch.Location = New-Object System.Drawing.Point(10, 32)
$txtSearch.Width = 340
$txtSearch.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$txtSearch.ForeColor = [System.Drawing.Color]::White
$txtSearch.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtSearch.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$xferForm.Controls.Add($txtSearch)

$listView = New-Object System.Windows.Forms.ListView
$listView.Location = New-Object System.Drawing.Point(10, 60)
$listView.Size = New-Object System.Drawing.Size(340, 205)
$listView.View = [System.Windows.Forms.View]::Details
$listView.FullRowSelect = $true
$listView.GridLines = $true
$listView.HeaderStyle = [System.Windows.Forms.ColumnHeaderStyle]::Nonclickable
$listView.BackColor = [System.Drawing.Color]::FromArgb(2, 6, 23)
$listView.ForeColor = [System.Drawing.Color]::White
$listView.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$listView.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
Enable-DoubleBuffering $listView

[void]$listView.Columns.Add("Topic / Software", 145)
[void]$listView.Columns.Add("Transfer Target", 190)
$xferForm.Controls.Add($listView)

$lblXferDetail = New-Object System.Windows.Forms.Label
$lblXferDetail.Text = "Click any row to copy the transfer target"
$lblXferDetail.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
$lblXferDetail.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblXferDetail.Location = New-Object System.Drawing.Point(10, 270)
$lblXferDetail.Size = New-Object System.Drawing.Size(340, 32)
$xferForm.Controls.Add($lblXferDetail)

$btnXferReturn = New-Object System.Windows.Forms.Button
$btnXferReturn.Text = "< Return"
$btnXferReturn.Location = New-Object System.Drawing.Point(10, 310)
$btnXferReturn.Size = New-Object System.Drawing.Size(105, 28)
$btnXferReturn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnXferReturn.FlatAppearance.BorderSize = 0
$btnXferReturn.BackColor = [System.Drawing.Color]::FromArgb(71, 85, 105)
$btnXferReturn.ForeColor = [System.Drawing.Color]::White
$btnXferReturn.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$btnXferReturn.Cursor = [System.Windows.Forms.Cursors]::Hand
$xferForm.Controls.Add($btnXferReturn)

$btnXferEdit = New-Object System.Windows.Forms.Button
$btnXferEdit.Text = "EDIT LIST"
$btnXferEdit.Location = New-Object System.Drawing.Point(125, 310)
$btnXferEdit.Size = New-Object System.Drawing.Size(110, 28)
$btnXferEdit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnXferEdit.FlatAppearance.BorderSize = 0
$btnXferEdit.BackColor = [System.Drawing.Color]::FromArgb(217, 119, 6)
$btnXferEdit.ForeColor = [System.Drawing.Color]::White
$btnXferEdit.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnXferEdit.Cursor = [System.Windows.Forms.Cursors]::Hand
$xferForm.Controls.Add($btnXferEdit)

$btnXferExit = New-Object System.Windows.Forms.Button
$btnXferExit.Text = "X Exit"
$btnXferExit.Location = New-Object System.Drawing.Point(245, 310)
$btnXferExit.Size = New-Object System.Drawing.Size(105, 28)
$btnXferExit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnXferExit.FlatAppearance.BorderSize = 0
$btnXferExit.BackColor = [System.Drawing.Color]::FromArgb(185, 28, 28)
$btnXferExit.ForeColor = [System.Drawing.Color]::White
$btnXferExit.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnXferExit.Cursor = [System.Windows.Forms.Cursors]::Hand
$xferForm.Controls.Add($btnXferExit)

$lblXferStatus = New-Object System.Windows.Forms.Label
$lblXferStatus.Text = ""
$lblXferStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
$lblXferStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblXferStatus.Location = New-Object System.Drawing.Point(10, 348)
$lblXferStatus.Size = New-Object System.Drawing.Size(340, 22)
$lblXferStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$xferForm.Controls.Add($lblXferStatus)

$xferTimer = New-Object System.Windows.Forms.Timer
$xferTimer.Interval = 10000
$xferTimer.Add_Tick({
    $xferTimer.Stop()
    $xferForm.Visible = $false
    Trim-ProcessMemory
})

function Filter-TransfersList($query) {
    $q = if ($query) { $query.Trim().ToLower() } else { "" }
    $filtered = if (-not $q) {
        $global:TransfersList
    } else {
        $global:TransfersList | Where-Object {
            $_.Item.ToLower().Contains($q) -or $_.Target.ToLower().Contains($q)
        }
    }

    Set-FastListViewItems $listView $filtered {
        param($item)
        $lvItem = New-Object System.Windows.Forms.ListViewItem($item.Item)
        [void]$lvItem.SubItems.Add($item.Target)
        $lvItem.Tag = $item
        return $lvItem
    }
}

$txtSearch.Add_TextChanged({ Filter-TransfersList $txtSearch.Text })

$listView.Add_SelectedIndexChanged({
    if ($listView.SelectedItems.Count -gt 0) {
        $item = $listView.SelectedItems[0].Tag
        Set-SafeClipboardText $item.Target
        $lblXferDetail.Text = "$($item.Item) -> $($item.Target)"
        $lblXferStatus.Text = "Copied to clipboard!"
        $xferTimer.Stop()
        $xferTimer.Start()
    }
})

$btnXferReturn.Add_Click({
    $xferTimer.Stop()
    $xferForm.Visible = $false
    $form.Visible = $true
    $form.Activate()
    $timer.Stop()
    $timer.Start()
})

$btnXferEdit.Add_Click({
    $xferTimer.Stop()
    $xferForm.Visible = $false
    [System.Diagnostics.Process]::Start("notepad.exe", $global:transfersFile)
    Trim-ProcessMemory
})

$xferForm.KeyPreview = $true
$xferForm.Add_KeyDown({
    param($s, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
        $xferTimer.Stop()
        $xferForm.Visible = $false
        Trim-ProcessMemory
    }
})
