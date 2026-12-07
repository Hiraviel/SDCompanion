# ==============================================================================
# Module: ui/DrivesForm.ps1
# Purpose: Network Drives UNC Mapping quick lookup with instant filtering
# ==============================================================================

$driveForm = New-Object System.Windows.Forms.Form
$driveForm.Text = "Network Drive Mapping Lookup"
$driveForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$driveForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$driveForm.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
$driveForm.TopMost = $true
$driveForm.ShowInTaskbar = $false
$driveForm.Size = New-Object System.Drawing.Size(440, 390)
$driveForm.Padding = New-Object System.Windows.Forms.Padding(8)
Enable-DoubleBuffering $driveForm

$drHeader = New-Object System.Windows.Forms.Label
$drHeader.Text = "NETWORK DRIVES MAPPING (KB0042666)"
$drHeader.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$drHeader.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
$drHeader.Dock = [System.Windows.Forms.DockStyle]::Top
$drHeader.Height = 22
$driveForm.Controls.Add($drHeader)
Enable-FormDrag $driveForm $drHeader
Enable-FormDrag $driveForm $driveForm

$txtDriveSearch = New-Object System.Windows.Forms.TextBox
$txtDriveSearch.Location = New-Object System.Drawing.Point(10, 32)
$txtDriveSearch.Width = 420
$txtDriveSearch.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
$txtDriveSearch.ForeColor = [System.Drawing.Color]::White
$txtDriveSearch.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$txtDriveSearch.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$driveForm.Controls.Add($txtDriveSearch)

$lvDrives = New-Object System.Windows.Forms.ListView
$lvDrives.Location = New-Object System.Drawing.Point(10, 60)
$lvDrives.Size = New-Object System.Drawing.Size(420, 205)
$lvDrives.View = [System.Windows.Forms.View]::Details
$lvDrives.FullRowSelect = $true
$lvDrives.GridLines = $true
$lvDrives.HeaderStyle = [System.Windows.Forms.ColumnHeaderStyle]::Nonclickable
$lvDrives.BackColor = [System.Drawing.Color]::FromArgb(2, 6, 23)
$lvDrives.ForeColor = [System.Drawing.Color]::White
$lvDrives.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$lvDrives.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
Enable-DoubleBuffering $lvDrives

[void]$lvDrives.Columns.Add("Drive", 65)
[void]$lvDrives.Columns.Add("Network Path (UNC)", 340)
$driveForm.Controls.Add($lvDrives)

$lblDriveDetail = New-Object System.Windows.Forms.Label
$lblDriveDetail.Text = "Click any row to copy the UNC network path"
$lblDriveDetail.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
$lblDriveDetail.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblDriveDetail.Location = New-Object System.Drawing.Point(10, 270)
$lblDriveDetail.Size = New-Object System.Drawing.Size(420, 32)
$driveForm.Controls.Add($lblDriveDetail)

$btnDriveReturn = New-Object System.Windows.Forms.Button
$btnDriveReturn.Text = "< Return"
$btnDriveReturn.Location = New-Object System.Drawing.Point(10, 310)
$btnDriveReturn.Size = New-Object System.Drawing.Size(125, 28)
$btnDriveReturn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnDriveReturn.FlatAppearance.BorderSize = 0
$btnDriveReturn.BackColor = [System.Drawing.Color]::FromArgb(71, 85, 105)
$btnDriveReturn.ForeColor = [System.Drawing.Color]::White
$btnDriveReturn.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$btnDriveReturn.Cursor = [System.Windows.Forms.Cursors]::Hand
$driveForm.Controls.Add($btnDriveReturn)

$btnDriveEdit = New-Object System.Windows.Forms.Button
$btnDriveEdit.Text = "EDIT LIST"
$btnDriveEdit.Location = New-Object System.Drawing.Point(150, 310)
$btnDriveEdit.Size = New-Object System.Drawing.Size(135, 28)
$btnDriveEdit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnDriveEdit.FlatAppearance.BorderSize = 0
$btnDriveEdit.BackColor = [System.Drawing.Color]::FromArgb(217, 119, 6)
$btnDriveEdit.ForeColor = [System.Drawing.Color]::White
$btnDriveEdit.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnDriveEdit.Cursor = [System.Windows.Forms.Cursors]::Hand
$driveForm.Controls.Add($btnDriveEdit)

$btnDriveExit = New-Object System.Windows.Forms.Button
$btnDriveExit.Text = "X Exit"
$btnDriveExit.Location = New-Object System.Drawing.Point(300, 310)
$btnDriveExit.Size = New-Object System.Drawing.Size(130, 28)
$btnDriveExit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$btnDriveExit.FlatAppearance.BorderSize = 0
$btnDriveExit.BackColor = [System.Drawing.Color]::FromArgb(185, 28, 28)
$btnDriveExit.ForeColor = [System.Drawing.Color]::White
$btnDriveExit.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
$btnDriveExit.Cursor = [System.Windows.Forms.Cursors]::Hand
$driveForm.Controls.Add($btnDriveExit)

$lblDriveStatus = New-Object System.Windows.Forms.Label
$lblDriveStatus.Text = ""
$lblDriveStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
$lblDriveStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblDriveStatus.Location = New-Object System.Drawing.Point(10, 348)
$lblDriveStatus.Size = New-Object System.Drawing.Size(420, 22)
$lblDriveStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$driveForm.Controls.Add($lblDriveStatus)

$driveTimer = New-Object System.Windows.Forms.Timer
$driveTimer.Interval = 10000
$driveTimer.Add_Tick({
    $driveTimer.Stop()
    $driveForm.Visible = $false
    Trim-ProcessMemory
})

function Filter-DrivesList($query) {
    $q = if ($query) { $query.Trim().ToLower() } else { "" }
    $filtered = if (-not $q) {
        $global:DrivesList
    } else {
        $global:DrivesList | Where-Object {
            $_.Drive.ToLower().Contains($q) -or $_.Path.ToLower().Contains($q)
        }
    }

    Set-FastListViewItems $lvDrives $filtered {
        param($item)
        $lvItem = New-Object System.Windows.Forms.ListViewItem($item.Drive)
        [void]$lvItem.SubItems.Add($item.Path)
        $lvItem.Tag = $item
        return $lvItem
    }
}

$txtDriveSearch.Add_TextChanged({ Filter-DrivesList $txtDriveSearch.Text })

$lvDrives.Add_SelectedIndexChanged({
    if ($lvDrives.SelectedItems.Count -gt 0) {
        $item = $lvDrives.SelectedItems[0].Tag
        Set-SafeClipboardText $item.Path
        $lblDriveDetail.Text = "$($item.Drive) -> $($item.Path)"
        $lblDriveStatus.Text = "Copied UNC path to clipboard!"
        $driveTimer.Stop()
        $driveTimer.Start()
    }
})

$btnDriveReturn.Add_Click({
    $driveTimer.Stop()
    $driveForm.Visible = $false
    $form.Visible = $true
    $form.Activate()
    $timer.Stop()
    $timer.Start()
})

$btnDriveEdit.Add_Click({
    $driveTimer.Stop()
    $driveForm.Visible = $false
    [System.Diagnostics.Process]::Start("notepad.exe", $global:drivesFile)
    Trim-ProcessMemory
})

$driveForm.KeyPreview = $true
$driveForm.Add_KeyDown({
    param($s, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
        $driveTimer.Stop()
        $driveForm.Visible = $false
        Trim-ProcessMemory
    }
})
