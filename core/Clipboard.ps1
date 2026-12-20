# ==============================================================================
# Module: core/Clipboard.ps1
# Purpose: Resilient clipboard formatting (PlainText, HTML Single-Spaced & Wipe)
# ==============================================================================

function Set-SafeClipboardText {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return $false }

    for ($attempt = 1; $attempt -le 3; $attempt++) {
        try {
            [System.Windows.Forms.Clipboard]::SetText($Text)
            return $true
        } catch {
            if ($attempt -eq 3) {
                Write-CompanionLog -Level "WARN" -Message "Clipboard SetText failed after 3 attempts: $($_.Exception.Message)"
            } else {
                Start-Sleep -Milliseconds 40
            }
        }
    }
    return $false
}

function Set-ClipboardSingleSpaced {
    param($Lines)
    if (-not $Lines) { return $false }
    if ($Lines -is [string]) {
        $Lines = $Lines -split "\r?\n"
    }

    $plainText = $Lines -join "`r`n"
    $dataObj = New-Object System.Windows.Forms.DataObject
    $dataObj.SetData([System.Windows.Forms.DataFormats]::UnicodeText, $plainText)

    $escaped = $Lines | ForEach-Object { $_ -replace '&', '&amp;' -replace '<', '&lt;' -replace '>', '&gt;' }
    $htmlFragment = $escaped -join "<br>"

    $headerTemplate = "Version:0.9`r`nStartHTML:{0:D8}`r`nEndHTML:{1:D8}`r`nStartFragment:{2:D8}`r`nEndFragment:{3:D8}`r`n"
    $htmlPrefix = "<html><head><meta charset=""utf-8""></head><body><!--StartFragment-->"
    $htmlSuffix = "<!--EndFragment--></body></html>"
    $dummy = [string]::Format($headerTemplate, 0, 0, 0, 0)

    $utf8 = [System.Text.Encoding]::UTF8
    $sHtml = $utf8.GetByteCount($dummy)
    $sFrag = $sHtml + $utf8.GetByteCount($htmlPrefix)
    $eFrag = $sFrag + $utf8.GetByteCount($htmlFragment)
    $eHtml = $eFrag + $utf8.GetByteCount($htmlSuffix)

    $header = [string]::Format($headerTemplate, $sHtml, $eHtml, $sFrag, $eFrag)
    $fullHtml = $header + $htmlPrefix + $htmlFragment + $htmlSuffix
    $dataObj.SetData([System.Windows.Forms.DataFormats]::Html, $fullHtml)

    for ($attempt = 1; $attempt -le 3; $attempt++) {
        try {
            [System.Windows.Forms.Clipboard]::SetDataObject($dataObj, $true)
            return $true
        } catch {
            if ($attempt -eq 3) {
                Write-CompanionLog -Level "WARN" -Message "Clipboard SetDataObject failed after 3 attempts: $($_.Exception.Message)"
            } else {
                Start-Sleep -Milliseconds 40
            }
        }
    }
    return $false
}

function Clear-ClipboardIfMatches {
    param([string]$ExpectedText)
    if ([string]::IsNullOrEmpty($ExpectedText)) { return $false }
    try {
        if ([System.Windows.Forms.Clipboard]::ContainsText()) {
            $current = [System.Windows.Forms.Clipboard]::GetText()
            if ($current -eq $ExpectedText) {
                [System.Windows.Forms.Clipboard]::Clear()
                return $true
            }
        }
    } catch {
        Write-CompanionLog -Level "WARN" -Message "Clear-ClipboardIfMatches failed: $($_.Exception.Message)"
    }
    return $false
}
