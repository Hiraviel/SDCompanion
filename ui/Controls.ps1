# ==============================================================================
# Module: ui/Controls.ps1
# Purpose: UI optimization helpers (DoubleBuffering, Fast ListView updates, Window Dragging)
# ==============================================================================

function Enable-DoubleBuffering($control) {
    if (-not $control) { return }
    try {
        $prop = [System.Windows.Forms.Control].GetProperty("DoubleBuffered", [System.Reflection.BindingFlags]::NonPublic -bor [System.Reflection.BindingFlags]::Instance)
        if ($prop) { $prop.SetValue($control, $true, $null) }
    } catch {}
}

function Set-FastListViewItems($listView, [System.Collections.IEnumerable]$items, [scriptblock]$builder) {
    if (-not $listView) { return }
    $listView.BeginUpdate()
    try {
        $listView.Items.Clear()
        $listItems = [System.Collections.Generic.List[System.Windows.Forms.ListViewItem]]::new()
        foreach ($item in $items) {
            $lvItem = & $builder $item
            if ($lvItem) {
                $listItems.Add($lvItem)
            }
        }
        if ($listItems.Count -gt 0) {
            $listView.Items.AddRange($listItems.ToArray())
        }
    } finally {
        $listView.EndUpdate()
    }
}

function Enable-FormDrag($targetForm, $dragHandleControl) {
    if (-not $targetForm -or -not $dragHandleControl) { return }
    [SDTool.FormDragger]::Attach($targetForm, $dragHandleControl)
}
