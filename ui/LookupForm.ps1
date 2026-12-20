# ==============================================================================
# Module: ui/LookupForm.ps1
# Purpose: Unified search & quick-copy window with debounce & keyboard nav
# ==============================================================================

$script:LookupViews = [System.Collections.Generic.List[hashtable]]::new()

function New-LookupForm {
    param([Parameter(Mandatory = $true)][hashtable]$Config)

    $w = $Config.Width
    $innerW = $w - 20

    $frm = New-Object System.Windows.Forms.Form
    $frm.Text = $Config.Title
    $frm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $frm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $frm.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
    $frm.TopMost = $true
    $frm.ShowInTaskbar = $false
    $hasOpen = [bool]$Config.EnableOpenUrl
    $frmH = if ($hasOpen) { 422 } else { 390 }
    $frm.Size = New-Object System.Drawing.Size($w, $frmH)
    $frm.Padding = New-Object System.Windows.Forms.Padding(8)
    Enable-DoubleBuffering $frm

    $hdr = New-Object System.Windows.Forms.Label
    $hdr.Text = $Config.HeaderText
    $hdr.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
    $hdr.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
    $hdr.Dock = [System.Windows.Forms.DockStyle]::Top
    $hdr.Height = 22
    $frm.Controls.Add($hdr)
    Enable-FormDrag $frm $hdr
    Enable-FormDrag $frm $frm

    $txtSearch = New-Object System.Windows.Forms.TextBox
    $txtSearch.Location = New-Object System.Drawing.Point(10, 32)
    $txtSearch.Width = $innerW
    $txtSearch.BackColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
    $txtSearch.ForeColor = [System.Drawing.Color]::White
    $txtSearch.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $txtSearch.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $frm.Controls.Add($txtSearch)

    $lv = New-Object System.Windows.Forms.ListView
    $lv.Location = New-Object System.Drawing.Point(10, 60)
    $lv.Size = New-Object System.Drawing.Size($innerW, 205)
    $lv.View = [System.Windows.Forms.View]::Details
    $lv.FullRowSelect = $true
    $lv.GridLines = $true
    $lv.HeaderStyle = [System.Windows.Forms.ColumnHeaderStyle]::Nonclickable
    $lv.BackColor = [System.Drawing.Color]::FromArgb(2, 6, 23)
    $lv.ForeColor = [System.Drawing.Color]::White
    $lv.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $lv.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
    Enable-DoubleBuffering $lv
    [void]$lv.Columns.Add($Config.Col1Header, $Config.Col1Width)
    [void]$lv.Columns.Add($Config.Col2Header, $Config.Col2Width)
    $frm.Controls.Add($lv)

    $lblDetail = New-Object System.Windows.Forms.Label
    $lblDetail.Text = $Config.DefaultDetail
    $lblDetail.ForeColor = [System.Drawing.Color]::FromArgb(56, 189, 248)
    $lblDetail.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
    $lblDetail.Location = New-Object System.Drawing.Point(10, 270)
    $lblDetail.Size = New-Object System.Drawing.Size($innerW, 32)
    $frm.Controls.Add($lblDetail)

    $btnOpen = $null
    $btnImport = $null
    $btnExport = $null
    if ($hasOpen) {
        $btnW = [int](($innerW - 20) / 3)
        $btnOpen = New-FlatButton -Text "OPEN URL" -Width $btnW -Height 26 `
            -Location (New-Object System.Drawing.Point(10, 308)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
        $btnImport = New-FlatButton -Text "IMPORT" -Width $btnW -Height 26 `
            -Location (New-Object System.Drawing.Point((10 + $btnW + 10), 308)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
        $btnExport = New-FlatButton -Text "EXPORT" -Width ($innerW - (2 * $btnW) - 20) -Height 26 `
            -Location (New-Object System.Drawing.Point((10 + (2 * ($btnW + 10))), 308)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))

        $btnReturn = New-FlatButton -Text "< Return" -Width $btnW -Height 26 `
            -Location (New-Object System.Drawing.Point(10, 340)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 8))
        $btnEdit = New-FlatButton -Text "EDIT LIST" -Width $btnW -Height 26 `
            -Location (New-Object System.Drawing.Point((10 + $btnW + 10), 340)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
        $btnExit = New-FlatButton -Text "X Exit" -Width ($innerW - (2 * $btnW) - 20) -Height 26 `
            -Location (New-Object System.Drawing.Point((10 + (2 * ($btnW + 10))), 340)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
        $frm.Controls.AddRange(@($btnOpen, $btnImport, $btnExport, $btnReturn, $btnEdit, $btnExit))
    } else {
        $btnW = [int](($innerW - 20) / 3)
        $btnReturn = New-FlatButton -Text "< Return" -Width $btnW -Height 28 `
            -Location (New-Object System.Drawing.Point(10, 310)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 8.5))
        $btnEdit = New-FlatButton -Text "EDIT LIST" -Width $btnW -Height 28 `
            -Location (New-Object System.Drawing.Point((10 + $btnW + 10), 310)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold))
        $btnExit = New-FlatButton -Text "X Exit" -Width ($innerW - (2 * $btnW) - 20) -Height 28 `
            -Location (New-Object System.Drawing.Point((10 + (2 * ($btnW + 10))), 310)) `
            -Font (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold))
        $frm.Controls.AddRange(@($btnReturn, $btnEdit, $btnExit))
    }

    $lblStatus = New-Object System.Windows.Forms.Label
    $lblStatus.Text = ""
    $lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(74, 222, 128)
    $lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
    $statusY = if ($hasOpen) { 374 } else { 348 }
    $lblStatus.Location = New-Object System.Drawing.Point(10, $statusY)
    $lblStatus.Size = New-Object System.Drawing.Size($innerW, 22)
    $lblStatus.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $frm.Controls.Add($lblStatus)

    $inactivityTimer = New-Object System.Windows.Forms.Timer
    $inactivityTimer.Interval = 10000

    $debounceTimer = New-Object System.Windows.Forms.Timer
    $debounceTimer.Interval = 110

    $view = @{
        Config        = $Config
        Form          = $frm
        Header        = $hdr
        TxtSearch     = $txtSearch
        ListView      = $lv
        LblDetail     = $lblDetail
        BtnOpen       = $btnOpen
        BtnImport     = $btnImport
        BtnExport     = $btnExport
        BtnReturn     = $btnReturn
        BtnEdit       = $btnEdit
        BtnExit       = $btnExit
        LblStatus     = $lblStatus
        Timer         = $inactivityTimer
        DebounceTimer = $debounceTimer
        DataItems     = @()
    }

    $refreshFilter = {
        param($queryText)
        $q = if ($queryText) { $queryText.Trim() } else { "" }
        $c1 = $view.Config.Col1Prop
        $c2 = $view.Config.Col2Prop

        $filtered = @(if (-not $q) {
            $view.DataItems
        } else {
            $cmp = [System.StringComparison]::OrdinalIgnoreCase
            $view.DataItems | Where-Object {
                ($_.$c1.IndexOf($q, $cmp) -ge 0) -or ($_.$c2.IndexOf($q, $cmp) -ge 0)
            }
        })

        Set-FastListViewItems -ListView $view.ListView -Items $filtered -Builder {
            param($item)
            $lvItem = New-Object System.Windows.Forms.ListViewItem([string]$item.$c1)
            [void]$lvItem.SubItems.Add([string]$item.$c2)
            $lvItem.Tag = $item
            return $lvItem
        }
    }.GetNewClosure()

    $copySelectedItem = {
        if ($view.ListView.SelectedItems.Count -gt 0) {
            $item = $view.ListView.SelectedItems[0].Tag
            $c1 = $view.Config.Col1Prop
            $c2 = $view.Config.Col2Prop
            $copyProp = $view.Config.CopyProp
            $valToCopy = [string]$item.$copyProp
            if (Set-SafeClipboardText $valToCopy) {
                [SDTool.ClipboardHistory]::Add($view.Config.Title.Split(" ")[0], $valToCopy, $null, $false)
                $view.LblDetail.Text = "$($item.$c1) -> $($item.$c2)"
                $view.LblStatus.Text = $view.Config.CopyStatusText
                $view.Timer.Stop()
                $view.Timer.Start()
            }
        }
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

    # Keyboard productivity: Down arrow moves to ListView; Enter copies top result
    $txtSearch.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Down -and $view.ListView.Items.Count -gt 0) {
            $e.SuppressKeyPress = $true
            $view.ListView.Focus()
            $view.ListView.Items[0].Selected = $true
        } elseif ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter -and $view.ListView.Items.Count -gt 0) {
            $e.SuppressKeyPress = $true
            $view.ListView.Items[0].Selected = $true
            & $copySelectedItem
        }
    }.GetNewClosure())

    $lv.Add_SelectedIndexChanged($copySelectedItem)

    if ($hasOpen -and $btnOpen) {
        $openSelectedUrl = {
            if ($view.ListView.SelectedItems.Count -gt 0) {
                $item = $view.ListView.SelectedItems[0].Tag
                $copyProp = $view.Config.CopyProp
                $urlVal = [string]$item.$copyProp
                if (Open-SafeBrowserUrl -Url $urlVal) {
                    $view.LblStatus.Text = "Opened in browser!"
                    $view.Timer.Stop()
                    $view.Timer.Start()
                } else {
                    $view.LblStatus.Text = "Invalid HTTP/HTTPS URL"
                }
            }
        }.GetNewClosure()

        $btnOpen.Add_Click($openSelectedUrl)
        $lv.Add_DoubleClick($openSelectedUrl)

        $btnImport.Add_Click({
            $view.Timer.Stop()
            $dlg = New-Object System.Windows.Forms.OpenFileDialog
            $dlg.Title = "Import Browser Bookmarks (HTML)"
            $dlg.Filter = "Bookmark HTML (*.html;*.htm)|*.html;*.htm|All files (*.*)|*.*"
            try {
                if ($dlg.ShowDialog($view.Form) -eq [System.Windows.Forms.DialogResult]::OK) {
                    $added = Import-BookmarksFile -HtmlPath $dlg.FileName
                    $view.DataItems = @(& $view.Config.DataLoader)
                    & $refreshFilter $view.TxtSearch.Text
                    $view.LblStatus.Text = "Imported $added new bookmark(s)!"
                }
            } catch {
                Write-CompanionLog -Level "ERROR" -Message "Bookmark import failed: $($_.Exception.Message)"
                $view.LblStatus.Text = "Import failed (see log)"
            } finally {
                $dlg.Dispose()
                $view.Timer.Stop()
                $view.Timer.Start()
            }
        }.GetNewClosure())

        $btnExport.Add_Click({
            $view.Timer.Stop()
            $dlg = New-Object System.Windows.Forms.SaveFileDialog
            $dlg.Title = "Export Bookmarks (HTML)"
            $dlg.Filter = "Bookmark HTML (*.html)|*.html"
            $dlg.FileName = "bookmarks_export.html"
            try {
                if ($dlg.ShowDialog($view.Form) -eq [System.Windows.Forms.DialogResult]::OK) {
                    $count = Export-BookmarksFile -HtmlPath $dlg.FileName
                    $view.LblStatus.Text = "Exported $count bookmark(s)!"
                }
            } catch {
                Write-CompanionLog -Level "ERROR" -Message "Bookmark export failed: $($_.Exception.Message)"
                $view.LblStatus.Text = "Export failed (see log)"
            } finally {
                $dlg.Dispose()
                $view.Timer.Stop()
                $view.Timer.Start()
            }
        }.GetNewClosure())
    }


    $lv.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
            $e.SuppressKeyPress = $true
            & $copySelectedItem
        } elseif ($e.KeyCode -eq [System.Windows.Forms.Keys]::Up -and $view.ListView.SelectedIndices.Count -gt 0 -and $view.ListView.SelectedIndices[0] -eq 0) {
            $e.SuppressKeyPress = $true
            $view.TxtSearch.Focus()
        }
    }.GetNewClosure())

    $btnReturn.Add_Click({
        $view.Timer.Stop()
        $view.DebounceTimer.Stop()
        $view.Form.Visible = $false
        if ($view.Config.OnReturn) { & $view.Config.OnReturn }
    }.GetNewClosure())

    $btnEdit.Add_Click({
        $view.Timer.Stop()
        $view.DebounceTimer.Stop()
        $view.Form.Visible = $false
        [void](Open-SafeTextEditor -BaseDir $view.Config.BaseDir -FilePath $view.Config.FilePath -DefaultContent $view.Config.DefaultFileHeader)
        Trim-ProcessMemory
    }.GetNewClosure())

    $btnExit.Add_Click({
        if ($view.Config.OnExit) { & $view.Config.OnExit }
    }.GetNewClosure())

    $frm.KeyPreview = $true
    $frm.Add_KeyDown({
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
        $loaded = @(& $view.Config.DataLoader)
        $view.DataItems = if ($loaded) { $loaded } else { @() }
        $view.DebounceTimer.Stop()
        $view.TxtSearch.Text = ""
        & $refreshFilter ""
        $view.LblDetail.Text = $view.Config.DefaultDetail
        $view.LblStatus.Text = ""
        if ($view.BtnOpen) {
            $view.BtnOpen.BackColor   = $view.BtnEdit.BackColor;   $view.BtnOpen.ForeColor   = $view.BtnEdit.ForeColor
            $view.BtnImport.BackColor = $view.BtnReturn.BackColor; $view.BtnImport.ForeColor = $view.BtnReturn.ForeColor
            $view.BtnExport.BackColor = $view.BtnReturn.BackColor; $view.BtnExport.ForeColor = $view.BtnReturn.ForeColor
        }
        $view.Form.Location = Get-ClampedScreenLocation -DesiredLocation $Location -FormSize $view.Form.Size
        $view.Form.Visible = $true
        $view.Form.Activate()
        $view.TxtSearch.Focus()
        $view.Timer.Stop()
        $view.Timer.Start()
    }.GetNewClosure()

    $script:LookupViews.Add($view)
    return $view
}
