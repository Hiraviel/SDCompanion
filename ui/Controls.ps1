# ==============================================================================
# Module: ui/Controls.ps1
# Purpose: UI optimization helpers (DoubleBuffering, Fast ListView, Clamping)
# ==============================================================================

function Enable-DoubleBuffering {
    param([Parameter(Mandatory = $true)]$Control)
    if (-not $Control) { return }
    try {
        $prop = [System.Windows.Forms.Control].GetProperty(
            "DoubleBuffered",
            [System.Reflection.BindingFlags]::NonPublic -bor [System.Reflection.BindingFlags]::Instance
        )
        if ($prop) { $prop.SetValue($Control, $true, $null) }
    } catch {
        Write-CompanionLog -Level "WARN" -Message "Enable-DoubleBuffering failed: $($_.Exception.Message)"
    }
}

function Set-FastListViewItems {
    param(
        [Parameter(Mandatory = $true)]$ListView,
        $Items,
        [Parameter(Mandatory = $true)][scriptblock]$Builder
    )
    if (-not $ListView) { return }
    $ListView.BeginUpdate()
    try {
        $ListView.Items.Clear()
        $listItems = [System.Collections.Generic.List[System.Windows.Forms.ListViewItem]]::new()
        if ($Items) {
            foreach ($item in @($Items)) {
                $lvItem = & $Builder $item
                if ($lvItem) { $listItems.Add($lvItem) }
            }
        }
        if ($listItems.Count -gt 0) {
            $ListView.Items.AddRange($listItems.ToArray())
        }
    } finally {
        $ListView.EndUpdate()
    }
}

function Enable-FormDrag {
    param($TargetForm, $DragHandleControl)
    if (-not $TargetForm -or -not $DragHandleControl) { return }
    [SDTool.FormDragger]::Attach($TargetForm, $DragHandleControl)
}

function New-FlatButton {
    param(
        [string]$Text,
        [int]$Width,
        [int]$Height,
        [System.Drawing.Point]$Location = [System.Drawing.Point]::Empty,
        [System.Drawing.Font]$Font = $null,
        [System.Drawing.Color]$BackColor = [System.Drawing.Color]::FromArgb(51, 65, 85),
        [System.Drawing.Color]$ForeColor = [System.Drawing.Color]::White
    )
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $Text
    $btn.Size = New-Object System.Drawing.Size($Width, $Height)
    if ($Location -ne [System.Drawing.Point]::Empty) { $btn.Location = $Location }
    $btn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $btn.FlatAppearance.BorderSize = 0
    $btn.BackColor = $BackColor
    $btn.ForeColor = $ForeColor
    if ($Font) { $btn.Font = $Font }
    $btn.Cursor = [System.Windows.Forms.Cursors]::Hand
    return $btn
}

function Get-ClampedScreenLocation {
    param(
        [Parameter(Mandatory = $true)][System.Drawing.Point]$DesiredLocation,
        [Parameter(Mandatory = $true)][System.Drawing.Size]$FormSize
    )
    $screen = [System.Windows.Forms.Screen]::FromPoint($DesiredLocation).WorkingArea
    $x = $DesiredLocation.X
    $y = $DesiredLocation.Y

    if (($x + $FormSize.Width) -gt $screen.Right) {
        $x = $screen.Right - $FormSize.Width - 6
    }
    if (($y + $FormSize.Height) -gt $screen.Bottom) {
        $y = $screen.Bottom - $FormSize.Height - 6
    }
    if ($x -lt $screen.Left) { $x = $screen.Left + 6 }
    if ($y -lt $screen.Top)  { $y = $screen.Top + 6 }

    return New-Object System.Drawing.Point($x, $y)
}
