# ==============================================================================
# Module: core/Clipboard.ps1
# Purpose: Resilient clipboard formatting (PlainText & HTML Single-Spaced)
# ==============================================================================

function Set-SafeClipboardText([string]$text) {
    if ([string]::IsNullOrEmpty($text)) { return }
    $attempts = 0
    $success = $false
    while (-not $success -and $attempts -lt 3) {
        $attempts++
        try {
            [System.Windows.Forms.Clipboard]::SetText($text)
            $success = $true
        } catch {
            Start-Sleep -Milliseconds 40
        }
    }
}

function Set-ClipboardSingleSpaced($lines) {
    if (-not $lines) { return }
    if ($lines -is [string]) {
        $lines = $lines -split "?
"
    }
    
    $plainText = $lines -join "`r`n"
    $dataObj = New-Object System.Windows.Forms.DataObject
    $dataObj.SetData([System.Windows.Forms.DataFormats]::UnicodeText, $plainText)

    $escaped = $lines | ForEach-Object { $_ -replace '&', '&amp;' -replace '<', '&lt;' -replace '>', '&gt;' }
    $htmlFragment = $escaped -join "<br>"

    $headerTemplate = "Version:0.9`r`nStartHTML:{0:D8}`r`nEndHTML:{1:D8}`r`nStartFragment:{2:D8}`r`nEndFragment:{3:D8}`r`n"
    $htmlPrefix = "<html><head><meta charset=""utf-8""></head><body><!--StartFragment-->"
    $htmlSuffix = "<!--EndFragment--></body></html>"
    $dummy = [string]::Format($headerTemplate, 0, 0, 0, 0)
    $sHtml = [System.Text.Encoding]::UTF8.GetByteCount($dummy)
    $sFrag = $sHtml + [System.Text.Encoding]::UTF8.GetByteCount($htmlPrefix)
    $eFrag = $sFrag + [System.Text.Encoding]::UTF8.GetByteCount($htmlFragment)
    $eHtml = $eFrag + [System.Text.Encoding]::UTF8.GetByteCount($htmlSuffix)

    $header = [string]::Format($headerTemplate, $sHtml, $eHtml, $sFrag, $eFrag)
    $fullHtml = $header + $htmlPrefix + $htmlFragment + $htmlSuffix
    $dataObj.SetData([System.Windows.Forms.DataFormats]::Html, $fullHtml)

    $attempts = 0
    $success = $false
    while (-not $success -and $attempts -lt 3) {
        $attempts++
        try {
            [System.Windows.Forms.Clipboard]::SetDataObject($dataObj, $true)
            $success = $true
        } catch {
            Start-Sleep -Milliseconds 40
        }
    }
}
