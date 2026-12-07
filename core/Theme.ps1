# ==============================================================================
# Module: core/Theme.ps1
# Purpose: 10 Curated Visual Skins (2027 Design Trends & High-Contrast Palettes)
# ==============================================================================

$global:themeConfigFile = Join-Path $scriptDir "theme.cfg"
$global:CurrentTheme = "Dark"
if (Test-Path $global:themeConfigFile) {
    try {
        $savedTheme = (Get-Content $global:themeConfigFile -Raw).Trim()
        if ($savedTheme) {
            $global:CurrentTheme = $savedTheme
        }
    } catch {}
}

$global:ThemeOrder = @(
    "Dark",
    "Light",
    "MidnightUI",
    "CyberLime",
    "VapourChrome",
    "AmberNoir",
    "ClassicTeal",
    "MidnightBrass",
    "EmeraldCream",
    "PlumDark"
)

$global:Themes = @{
    # 1. Signature Dark Honeycomb (Original Warm Obsidian & Amber Honey)
    "Dark" = @{
        Name            = "Dark Honeycomb"
        MainBg          = [System.Drawing.Color]::FromArgb(28, 24, 22)
        RightColBg      = [System.Drawing.Color]::FromArgb(38, 31, 27)
        CardBg          = [System.Drawing.Color]::FromArgb(24, 20, 18)
        InputBg         = [System.Drawing.Color]::FromArgb(44, 37, 33)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(18, 14, 12)
        TextPrimary     = [System.Drawing.Color]::FromArgb(255, 253, 208)
        TextSecondary   = [System.Drawing.Color]::FromArgb(249, 224, 118)
        TextDark        = [System.Drawing.Color]::FromArgb(35, 20, 5)
        TextMuted       = [System.Drawing.Color]::FromArgb(180, 155, 130)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(255, 193, 7)
        BtnTBg          = [System.Drawing.Color]::FromArgb(44, 37, 33)
        BtnTFg          = [System.Drawing.Color]::FromArgb(255, 253, 208)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(255, 193, 7)
        BtnEditFg       = [System.Drawing.Color]::FromArgb(35, 20, 5)
        BtnExitBg       = [System.Drawing.Color]::FromArgb(137, 81, 41)
        BtnExitFg       = [System.Drawing.Color]::FromArgb(255, 253, 208)
        TzHdrFg         = [System.Drawing.Color]::FromArgb(255, 193, 7)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(24, 20, 18)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(249, 224, 118)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(255, 193, 7)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(35, 20, 5)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(249, 224, 118)
        BtnPingFg       = [System.Drawing.Color]::FromArgb(45, 32, 10)
        BtnXferBg       = [System.Drawing.Color]::FromArgb(137, 81, 41)
        BtnXferFg       = [System.Drawing.Color]::FromArgb(255, 253, 208)
        BtnKbBg         = [System.Drawing.Color]::FromArgb(255, 253, 208)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(110, 60, 25)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(175, 110, 55)
        BtnDriveFg      = [System.Drawing.Color]::FromArgb(255, 253, 208)
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(219, 39, 119)
        BtnPwdFg        = [System.Drawing.Color]::FromArgb(255, 253, 208)
        BtnStartBg      = [System.Drawing.Color]::FromArgb(255, 193, 7)
        BtnStartFg      = [System.Drawing.Color]::FromArgb(35, 20, 5)
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(65, 52, 45)
        BtnReturnFg     = [System.Drawing.Color]::FromArgb(255, 253, 208)
        StatusOk        = [System.Drawing.Color]::FromArgb(249, 224, 118)
        StatusErr       = [System.Drawing.Color]::FromArgb(239, 68, 68)
        StatusInfo      = [System.Drawing.Color]::FromArgb(255, 193, 7)
    }

    # 2. Signature Light Honeycomb (Original Warm Ivory & Amber Bronze)
    "Light" = @{
        Name            = "Light Honeycomb"
        MainBg          = [System.Drawing.Color]::FromArgb(255, 253, 242)
        RightColBg      = [System.Drawing.Color]::FromArgb(248, 243, 230)
        CardBg          = [System.Drawing.Color]::FromArgb(255, 255, 255)
        InputBg         = [System.Drawing.Color]::FromArgb(255, 255, 255)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(244, 238, 222)
        TextPrimary     = [System.Drawing.Color]::FromArgb(50, 32, 15)
        TextSecondary   = [System.Drawing.Color]::FromArgb(137, 81, 41)
        TextDark        = [System.Drawing.Color]::FromArgb(35, 20, 5)
        TextMuted       = [System.Drawing.Color]::FromArgb(140, 115, 90)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(110, 60, 25)
        BtnTBg          = [System.Drawing.Color]::FromArgb(244, 237, 222)
        BtnTFg          = [System.Drawing.Color]::FromArgb(80, 50, 25)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(255, 193, 7)
        BtnEditFg       = [System.Drawing.Color]::FromArgb(35, 20, 5)
        BtnExitBg       = [System.Drawing.Color]::FromArgb(137, 81, 41)
        BtnExitFg       = [System.Drawing.Color]::FromArgb(255, 253, 208)
        TzHdrFg         = [System.Drawing.Color]::FromArgb(137, 81, 41)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(255, 255, 255)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(137, 81, 41)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(255, 193, 7)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(35, 20, 5)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(249, 224, 118)
        BtnPingFg       = [System.Drawing.Color]::FromArgb(45, 32, 10)
        BtnXferBg       = [System.Drawing.Color]::FromArgb(137, 81, 41)
        BtnXferFg       = [System.Drawing.Color]::FromArgb(255, 253, 208)
        BtnKbBg         = [System.Drawing.Color]::FromArgb(255, 253, 208)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(110, 60, 25)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(175, 110, 55)
        BtnDriveFg      = [System.Drawing.Color]::FromArgb(255, 253, 208)
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(190, 24, 93)
        BtnPwdFg        = [System.Drawing.Color]::FromArgb(255, 255, 255)
        BtnStartBg      = [System.Drawing.Color]::FromArgb(255, 193, 7)
        BtnStartFg      = [System.Drawing.Color]::FromArgb(35, 20, 5)
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(220, 210, 195)
        BtnReturnFg     = [System.Drawing.Color]::FromArgb(60, 40, 20)
        StatusOk        = [System.Drawing.Color]::FromArgb(137, 81, 41)
        StatusErr       = [System.Drawing.Color]::FromArgb(185, 28, 28)
        StatusInfo      = [System.Drawing.Color]::FromArgb(175, 110, 55)
    }

    # 3. Midnight UI (#23 Onething: Deep Naval Blue + Electric Sky Accents)
    "MidnightUI" = @{
        Name            = "Midnight UI (Electric Blue)"
        MainBg          = [System.Drawing.Color]::FromArgb(15, 23, 42)
        RightColBg      = [System.Drawing.Color]::FromArgb(2, 6, 23)
        CardBg          = [System.Drawing.Color]::FromArgb(11, 15, 26)
        InputBg         = [System.Drawing.Color]::FromArgb(30, 41, 59)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(8, 12, 20)
        TextPrimary     = [System.Drawing.Color]::FromArgb(248, 250, 252)
        TextSecondary   = [System.Drawing.Color]::FromArgb(56, 189, 248)
        TextDark        = [System.Drawing.Color]::FromArgb(15, 23, 42)
        TextMuted       = [System.Drawing.Color]::FromArgb(148, 163, 184)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(56, 189, 248)
        BtnTBg          = [System.Drawing.Color]::FromArgb(30, 41, 59)
        BtnTFg          = [System.Drawing.Color]::FromArgb(241, 245, 249)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(2, 132, 199)
        BtnEditFg       = [System.Drawing.Color]::White
        BtnExitBg       = [System.Drawing.Color]::FromArgb(190, 24, 93)
        BtnExitFg       = [System.Drawing.Color]::White
        TzHdrFg         = [System.Drawing.Color]::FromArgb(56, 189, 248)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(15, 23, 42)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(56, 189, 248)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(245, 158, 11)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(14, 165, 233)
        BtnPingFg       = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnXferBg       = [System.Drawing.Color]::FromArgb(99, 102, 241)
        BtnXferFg       = [System.Drawing.Color]::White
        BtnKbBg         = [System.Drawing.Color]::FromArgb(20, 184, 166)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(59, 130, 246)
        BtnDriveFg      = [System.Drawing.Color]::White
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(168, 85, 247)
        BtnPwdFg        = [System.Drawing.Color]::White
        BtnStartBg      = [System.Drawing.Color]::FromArgb(14, 165, 233)
        BtnStartFg      = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(51, 65, 85)
        BtnReturnFg     = [System.Drawing.Color]::FromArgb(248, 250, 252)
        StatusOk        = [System.Drawing.Color]::FromArgb(74, 222, 128)
        StatusErr       = [System.Drawing.Color]::FromArgb(244, 63, 94)
        StatusInfo      = [System.Drawing.Color]::FromArgb(56, 189, 248)
    }

    # 4. Cyber Lime & Ink (#40 2027 Trend: High-Energy Jet Black & Neon Lime)
    "CyberLime" = @{
        Name            = "Cyber Lime & Ink (Neon Tech)"
        MainBg          = [System.Drawing.Color]::FromArgb(20, 22, 25)
        RightColBg      = [System.Drawing.Color]::FromArgb(10, 12, 15)
        CardBg          = [System.Drawing.Color]::FromArgb(16, 18, 20)
        InputBg         = [System.Drawing.Color]::FromArgb(32, 35, 40)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(6, 8, 10)
        TextPrimary     = [System.Drawing.Color]::FromArgb(240, 245, 240)
        TextSecondary   = [System.Drawing.Color]::FromArgb(163, 230, 53)
        TextDark        = [System.Drawing.Color]::FromArgb(10, 12, 15)
        TextMuted       = [System.Drawing.Color]::FromArgb(140, 150, 140)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(163, 230, 53)
        BtnTBg          = [System.Drawing.Color]::FromArgb(32, 35, 40)
        BtnTFg          = [System.Drawing.Color]::FromArgb(240, 245, 240)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(132, 204, 22)
        BtnEditFg       = [System.Drawing.Color]::FromArgb(10, 12, 15)
        BtnExitBg       = [System.Drawing.Color]::FromArgb(225, 29, 72)
        BtnExitFg       = [System.Drawing.Color]::White
        TzHdrFg         = [System.Drawing.Color]::FromArgb(163, 230, 53)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(20, 22, 25)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(163, 230, 53)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(234, 179, 8)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(10, 12, 15)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(132, 204, 22)
        BtnPingFg       = [System.Drawing.Color]::FromArgb(10, 12, 15)
        BtnXferBg       = [System.Drawing.Color]::FromArgb(75, 85, 99)
        BtnXferFg       = [System.Drawing.Color]::White
        BtnKbBg         = [System.Drawing.Color]::FromArgb(163, 230, 53)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(10, 12, 15)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(55, 65, 81)
        BtnDriveFg      = [System.Drawing.Color]::FromArgb(240, 245, 240)
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(244, 63, 94)
        BtnPwdFg        = [System.Drawing.Color]::White
        BtnStartBg      = [System.Drawing.Color]::FromArgb(132, 204, 22)
        BtnStartFg      = [System.Drawing.Color]::FromArgb(10, 12, 15)
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(50, 55, 62)
        BtnReturnFg     = [System.Drawing.Color]::White
        StatusOk        = [System.Drawing.Color]::FromArgb(163, 230, 53)
        StatusErr       = [System.Drawing.Color]::FromArgb(244, 63, 94)
        StatusInfo      = [System.Drawing.Color]::FromArgb(132, 204, 22)
    }

    # 5. Vapour Chrome (#42 2027 Trend: Gunmetal Slate & Brushed Cool Chrome)
    "VapourChrome" = @{
        Name            = "Vapour Chrome (Slate & Ice)"
        MainBg          = [System.Drawing.Color]::FromArgb(30, 36, 44)
        RightColBg      = [System.Drawing.Color]::FromArgb(21, 26, 32)
        CardBg          = [System.Drawing.Color]::FromArgb(25, 30, 38)
        InputBg         = [System.Drawing.Color]::FromArgb(44, 52, 62)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(15, 18, 22)
        TextPrimary     = [System.Drawing.Color]::FromArgb(241, 245, 249)
        TextSecondary   = [System.Drawing.Color]::FromArgb(125, 211, 252)
        TextDark        = [System.Drawing.Color]::FromArgb(15, 23, 42)
        TextMuted       = [System.Drawing.Color]::FromArgb(148, 163, 184)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(186, 230, 253)
        BtnTBg          = [System.Drawing.Color]::FromArgb(44, 52, 62)
        BtnTFg          = [System.Drawing.Color]::FromArgb(241, 245, 249)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(56, 189, 248)
        BtnEditFg       = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnExitBg       = [System.Drawing.Color]::FromArgb(159, 18, 57)
        BtnExitFg       = [System.Drawing.Color]::White
        TzHdrFg         = [System.Drawing.Color]::FromArgb(125, 211, 252)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(30, 36, 44)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(125, 211, 252)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(251, 191, 36)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(56, 189, 248)
        BtnPingFg       = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnXferBg       = [System.Drawing.Color]::FromArgb(71, 85, 105)
        BtnXferFg       = [System.Drawing.Color]::White
        BtnKbBg         = [System.Drawing.Color]::FromArgb(148, 163, 184)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(96, 165, 250)
        BtnDriveFg      = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(129, 140, 248)
        BtnPwdFg        = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnStartBg      = [System.Drawing.Color]::FromArgb(56, 189, 248)
        BtnStartFg      = [System.Drawing.Color]::FromArgb(15, 23, 42)
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(55, 65, 81)
        BtnReturnFg     = [System.Drawing.Color]::White
        StatusOk        = [System.Drawing.Color]::FromArgb(56, 189, 248)
        StatusErr       = [System.Drawing.Color]::FromArgb(248, 113, 113)
        StatusInfo      = [System.Drawing.Color]::FromArgb(125, 211, 252)
    }

    # 6. Amber Noir (#25 Onething: Pitch Obsidian + Golden Amber Accents)
    "AmberNoir" = @{
        Name            = "Amber Noir (Obsidian Gold)"
        MainBg          = [System.Drawing.Color]::FromArgb(20, 20, 22)
        RightColBg      = [System.Drawing.Color]::FromArgb(12, 12, 14)
        CardBg          = [System.Drawing.Color]::FromArgb(16, 16, 18)
        InputBg         = [System.Drawing.Color]::FromArgb(32, 32, 36)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(8, 8, 10)
        TextPrimary     = [System.Drawing.Color]::FromArgb(250, 250, 250)
        TextSecondary   = [System.Drawing.Color]::FromArgb(245, 158, 11)
        TextDark        = [System.Drawing.Color]::FromArgb(12, 12, 14)
        TextMuted       = [System.Drawing.Color]::FromArgb(160, 160, 160)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(251, 191, 36)
        BtnTBg          = [System.Drawing.Color]::FromArgb(32, 32, 36)
        BtnTFg          = [System.Drawing.Color]::FromArgb(250, 250, 250)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(217, 119, 6)
        BtnEditFg       = [System.Drawing.Color]::White
        BtnExitBg       = [System.Drawing.Color]::FromArgb(185, 28, 28)
        BtnExitFg       = [System.Drawing.Color]::White
        TzHdrFg         = [System.Drawing.Color]::FromArgb(245, 158, 11)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(20, 20, 22)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(245, 158, 11)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(245, 158, 11)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(12, 12, 14)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(217, 119, 6)
        BtnPingFg       = [System.Drawing.Color]::White
        BtnXferBg       = [System.Drawing.Color]::FromArgb(180, 83, 9)
        BtnXferFg       = [System.Drawing.Color]::White
        BtnKbBg         = [System.Drawing.Color]::FromArgb(251, 191, 36)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(12, 12, 14)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(146, 64, 14)
        BtnDriveFg      = [System.Drawing.Color]::White
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(244, 63, 94)
        BtnPwdFg        = [System.Drawing.Color]::White
        BtnStartBg      = [System.Drawing.Color]::FromArgb(245, 158, 11)
        BtnStartFg      = [System.Drawing.Color]::FromArgb(12, 12, 14)
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(45, 45, 50)
        BtnReturnFg     = [System.Drawing.Color]::White
        StatusOk        = [System.Drawing.Color]::FromArgb(251, 191, 36)
        StatusErr       = [System.Drawing.Color]::FromArgb(239, 68, 68)
        StatusInfo      = [System.Drawing.Color]::FromArgb(245, 158, 11)
    }

    # 7. Classic Teal (#7 Onething: Deep Petrol Teal + Vibrant Cyan)
    "ClassicTeal" = @{
        Name            = "Classic Teal (Corporate Aqua)"
        MainBg          = [System.Drawing.Color]::FromArgb(19, 42, 46)
        RightColBg      = [System.Drawing.Color]::FromArgb(12, 28, 31)
        CardBg          = [System.Drawing.Color]::FromArgb(15, 34, 38)
        InputBg         = [System.Drawing.Color]::FromArgb(27, 58, 64)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(8, 20, 22)
        TextPrimary     = [System.Drawing.Color]::FromArgb(240, 253, 250)
        TextSecondary   = [System.Drawing.Color]::FromArgb(45, 212, 191)
        TextDark        = [System.Drawing.Color]::FromArgb(8, 20, 22)
        TextMuted       = [System.Drawing.Color]::FromArgb(153, 210, 205)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(45, 212, 191)
        BtnTBg          = [System.Drawing.Color]::FromArgb(27, 58, 64)
        BtnTFg          = [System.Drawing.Color]::FromArgb(240, 253, 250)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(20, 184, 166)
        BtnEditFg       = [System.Drawing.Color]::FromArgb(8, 20, 22)
        BtnExitBg       = [System.Drawing.Color]::FromArgb(190, 24, 93)
        BtnExitFg       = [System.Drawing.Color]::White
        TzHdrFg         = [System.Drawing.Color]::FromArgb(45, 212, 191)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(19, 42, 46)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(45, 212, 191)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(234, 179, 8)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(8, 20, 22)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(13, 148, 136)
        BtnPingFg       = [System.Drawing.Color]::White
        BtnXferBg       = [System.Drawing.Color]::FromArgb(15, 118, 110)
        BtnXferFg       = [System.Drawing.Color]::White
        BtnKbBg         = [System.Drawing.Color]::FromArgb(45, 212, 191)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(8, 20, 22)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(17, 94, 89)
        BtnDriveFg      = [System.Drawing.Color]::White
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(236, 72, 153)
        BtnPwdFg        = [System.Drawing.Color]::White
        BtnStartBg      = [System.Drawing.Color]::FromArgb(20, 184, 166)
        BtnStartFg      = [System.Drawing.Color]::FromArgb(8, 20, 22)
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(35, 75, 82)
        BtnReturnFg     = [System.Drawing.Color]::White
        StatusOk        = [System.Drawing.Color]::FromArgb(45, 212, 191)
        StatusErr       = [System.Drawing.Color]::FromArgb(239, 68, 68)
        StatusInfo      = [System.Drawing.Color]::FromArgb(20, 184, 166)
    }

    # 8. Midnight & Brass (#38 Onething: Executive Deep Navy & Metallic Brass)
    "MidnightBrass" = @{
        Name            = "Midnight & Brass (Executive Luxury)"
        MainBg          = [System.Drawing.Color]::FromArgb(21, 25, 34)
        RightColBg      = [System.Drawing.Color]::FromArgb(14, 17, 24)
        CardBg          = [System.Drawing.Color]::FromArgb(18, 21, 29)
        InputBg         = [System.Drawing.Color]::FromArgb(33, 39, 53)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(9, 11, 16)
        TextPrimary     = [System.Drawing.Color]::FromArgb(248, 245, 237)
        TextSecondary   = [System.Drawing.Color]::FromArgb(212, 175, 55)
        TextDark        = [System.Drawing.Color]::FromArgb(14, 17, 24)
        TextMuted       = [System.Drawing.Color]::FromArgb(165, 160, 145)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(229, 199, 107)
        BtnTBg          = [System.Drawing.Color]::FromArgb(33, 39, 53)
        BtnTFg          = [System.Drawing.Color]::FromArgb(248, 245, 237)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(212, 175, 55)
        BtnEditFg       = [System.Drawing.Color]::FromArgb(14, 17, 24)
        BtnExitBg       = [System.Drawing.Color]::FromArgb(153, 27, 27)
        BtnExitFg       = [System.Drawing.Color]::White
        TzHdrFg         = [System.Drawing.Color]::FromArgb(212, 175, 55)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(21, 25, 34)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(212, 175, 55)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(212, 175, 55)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(14, 17, 24)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(184, 142, 38)
        BtnPingFg       = [System.Drawing.Color]::White
        BtnXferBg       = [System.Drawing.Color]::FromArgb(70, 78, 97)
        BtnXferFg       = [System.Drawing.Color]::FromArgb(248, 245, 237)
        BtnKbBg         = [System.Drawing.Color]::FromArgb(212, 175, 55)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(14, 17, 24)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(54, 62, 80)
        BtnDriveFg      = [System.Drawing.Color]::FromArgb(248, 245, 237)
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(190, 75, 100)
        BtnPwdFg        = [System.Drawing.Color]::White
        BtnStartBg      = [System.Drawing.Color]::FromArgb(212, 175, 55)
        BtnStartFg      = [System.Drawing.Color]::FromArgb(14, 17, 24)
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(50, 58, 76)
        BtnReturnFg     = [System.Drawing.Color]::White
        StatusOk        = [System.Drawing.Color]::FromArgb(229, 199, 107)
        StatusErr       = [System.Drawing.Color]::FromArgb(239, 68, 68)
        StatusInfo      = [System.Drawing.Color]::FromArgb(212, 175, 55)
    }

    # 9. Emerald & Cream (#36 Onething: Nordic Pine Emerald & Warm Cream)
    "EmeraldCream" = @{
        Name            = "Emerald & Cream (Nordic Forest)"
        MainBg          = [System.Drawing.Color]::FromArgb(16, 36, 28)
        RightColBg      = [System.Drawing.Color]::FromArgb(10, 24, 18)
        CardBg          = [System.Drawing.Color]::FromArgb(13, 30, 23)
        InputBg         = [System.Drawing.Color]::FromArgb(24, 52, 40)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(6, 16, 12)
        TextPrimary     = [System.Drawing.Color]::FromArgb(254, 252, 240)
        TextSecondary   = [System.Drawing.Color]::FromArgb(110, 231, 183)
        TextDark        = [System.Drawing.Color]::FromArgb(10, 24, 18)
        TextMuted       = [System.Drawing.Color]::FromArgb(160, 190, 175)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(167, 243, 208)
        BtnTBg          = [System.Drawing.Color]::FromArgb(24, 52, 40)
        BtnTFg          = [System.Drawing.Color]::FromArgb(254, 252, 240)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(217, 119, 6)
        BtnEditFg       = [System.Drawing.Color]::White
        BtnExitBg       = [System.Drawing.Color]::FromArgb(185, 28, 28)
        BtnExitFg       = [System.Drawing.Color]::White
        TzHdrFg         = [System.Drawing.Color]::FromArgb(110, 231, 183)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(16, 36, 28)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(110, 231, 183)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(245, 158, 11)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(10, 24, 18)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(5, 150, 105)
        BtnPingFg       = [System.Drawing.Color]::White
        BtnXferBg       = [System.Drawing.Color]::FromArgb(4, 120, 87)
        BtnXferFg       = [System.Drawing.Color]::White
        BtnKbBg         = [System.Drawing.Color]::FromArgb(110, 231, 183)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(10, 24, 18)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(6, 95, 70)
        BtnDriveFg      = [System.Drawing.Color]::White
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(245, 158, 11)
        BtnPwdFg        = [System.Drawing.Color]::FromArgb(10, 24, 18)
        BtnStartBg      = [System.Drawing.Color]::FromArgb(5, 150, 105)
        BtnStartFg      = [System.Drawing.Color]::White
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(35, 70, 55)
        BtnReturnFg     = [System.Drawing.Color]::White
        StatusOk        = [System.Drawing.Color]::FromArgb(110, 231, 183)
        StatusErr       = [System.Drawing.Color]::FromArgb(239, 68, 68)
        StatusInfo      = [System.Drawing.Color]::FromArgb(5, 150, 105)
    }

    # 10. Plum Dark (#26 Onething: Deep Royal Velvet & Radiant Orchid)
    "PlumDark" = @{
        Name            = "Plum Dark (Cyberpunk Violet)"
        MainBg          = [System.Drawing.Color]::FromArgb(33, 21, 46)
        RightColBg      = [System.Drawing.Color]::FromArgb(21, 13, 31)
        CardBg          = [System.Drawing.Color]::FromArgb(27, 17, 38)
        InputBg         = [System.Drawing.Color]::FromArgb(48, 32, 66)
        ConsoleBg       = [System.Drawing.Color]::FromArgb(14, 8, 20)
        TextPrimary     = [System.Drawing.Color]::FromArgb(250, 245, 255)
        TextSecondary   = [System.Drawing.Color]::FromArgb(216, 180, 254)
        TextDark        = [System.Drawing.Color]::FromArgb(21, 13, 31)
        TextMuted       = [System.Drawing.Color]::FromArgb(175, 150, 195)
        ConsoleFg       = [System.Drawing.Color]::FromArgb(233, 213, 255)
        BtnTBg          = [System.Drawing.Color]::FromArgb(48, 32, 66)
        BtnTFg          = [System.Drawing.Color]::FromArgb(250, 245, 255)
        BtnEditBg       = [System.Drawing.Color]::FromArgb(192, 132, 252)
        BtnEditFg       = [System.Drawing.Color]::FromArgb(21, 13, 31)
        BtnExitBg       = [System.Drawing.Color]::FromArgb(190, 24, 93)
        BtnExitFg       = [System.Drawing.Color]::White
        TzHdrFg         = [System.Drawing.Color]::FromArgb(216, 180, 254)
        TzBtnBg         = [System.Drawing.Color]::FromArgb(33, 21, 46)
        TzBtnFg         = [System.Drawing.Color]::FromArgb(216, 180, 254)
        BtnOutageBg     = [System.Drawing.Color]::FromArgb(245, 158, 11)
        BtnOutageFg     = [System.Drawing.Color]::FromArgb(21, 13, 31)
        BtnPingBg       = [System.Drawing.Color]::FromArgb(147, 51, 234)
        BtnPingFg       = [System.Drawing.Color]::White
        BtnXferBg       = [System.Drawing.Color]::FromArgb(126, 34, 206)
        BtnXferFg       = [System.Drawing.Color]::White
        BtnKbBg         = [System.Drawing.Color]::FromArgb(216, 180, 254)
        BtnKbFg         = [System.Drawing.Color]::FromArgb(21, 13, 31)
        BtnDriveBg      = [System.Drawing.Color]::FromArgb(107, 33, 168)
        BtnDriveFg      = [System.Drawing.Color]::White
        BtnPwdBg        = [System.Drawing.Color]::FromArgb(244, 63, 94)
        BtnPwdFg        = [System.Drawing.Color]::White
        BtnStartBg      = [System.Drawing.Color]::FromArgb(147, 51, 234)
        BtnStartFg      = [System.Drawing.Color]::White
        BtnReturnBg     = [System.Drawing.Color]::FromArgb(60, 40, 80)
        BtnReturnFg     = [System.Drawing.Color]::White
        StatusOk        = [System.Drawing.Color]::FromArgb(216, 180, 254)
        StatusErr       = [System.Drawing.Color]::FromArgb(239, 68, 68)
        StatusInfo      = [System.Drawing.Color]::FromArgb(192, 132, 252)
    }
}

function Apply-Theme ($themeName) {
    if (-not $global:Themes.ContainsKey($themeName)) { $themeName = "Dark" }
    $global:CurrentTheme = $themeName
    $t = $global:Themes[$themeName]
    try {
        [System.IO.File]::WriteAllText($global:themeConfigFile, $themeName, [System.Text.Encoding]::UTF8)
    } catch {}

    # 1. Main Dock Form & Panels
    if ($form) {
        $form.BackColor = $t.MainBg
        $colRight.BackColor = $t.RightColBg

        for ($i = 1; $i -le 8; $i++) {
            if ($btnTemplateList -and $btnTemplateList.ContainsKey($i)) {
                $btnTemplateList[$i].BackColor = $t.BtnTBg
                $btnTemplateList[$i].ForeColor = $t.BtnTFg
            }
        }
        if ($btnEdit)  { $btnEdit.BackColor  = $t.BtnEditBg;  $btnEdit.ForeColor  = $t.BtnEditFg }
        if ($btnExit)  { $btnExit.BackColor  = $t.BtnExitBg;  $btnExit.ForeColor  = $t.BtnExitFg }

        if ($lblTzHeader) { $lblTzHeader.ForeColor = $t.TzHdrFg }
        if ($tzButtons) {
            foreach ($k in $tzButtons.Keys) {
                $tzButtons[$k].BackColor = $t.TzBtnBg
                $tzButtons[$k].ForeColor = $t.TzBtnFg
            }
        }

        if ($btnOutage) { $btnOutage.BackColor = $t.BtnOutageBg; $btnOutage.ForeColor = $t.BtnOutageFg }
        if ($btnPing)   { $btnPing.BackColor   = $t.BtnPingBg;   $btnPing.ForeColor   = $t.BtnPingFg }
        if ($btnXfer)   { $btnXfer.BackColor   = $t.BtnXferBg;   $btnXfer.ForeColor   = $t.BtnXferFg }
        if ($btnKb)     { $btnKb.BackColor     = $t.BtnKbBg;     $btnKb.ForeColor     = $t.BtnKbFg }
        if ($btnDrive)  { $btnDrive.BackColor  = $t.BtnDriveBg;  $btnDrive.ForeColor  = $t.BtnDriveFg }
        if ($btnPwd)    { $btnPwd.BackColor    = $t.BtnPwdBg;    $btnPwd.ForeColor    = $t.BtnPwdFg }
    }

    # 2. Ping Diagnostics Window
    if ($pingForm) {
        $pingForm.BackColor    = $t.RightColBg
        $pHeader.ForeColor     = $t.TzHdrFg
        $lblWan.ForeColor      = $t.TextPrimary
        $txtWan.BackColor      = $t.InputBg
        $txtWan.ForeColor      = $t.TextPrimary
        $lblLan.ForeColor      = $t.TextPrimary
        $txtLan.BackColor      = $t.InputBg
        $txtLan.ForeColor      = $t.TextPrimary
        $lblGw.ForeColor       = $t.TextPrimary
        $txtGw.BackColor       = $t.InputBg
        $txtGw.ForeColor       = $t.TextPrimary
        $txtConsole.BackColor  = $t.ConsoleBg
        $txtConsole.ForeColor  = $t.ConsoleFg
        $btnStart.BackColor    = $t.BtnStartBg
        $btnStart.ForeColor    = $t.BtnStartFg
        $btnReturn.BackColor   = $t.BtnReturnBg
        $btnReturn.ForeColor   = $t.BtnReturnFg
        $btnPingExit.BackColor = $t.BtnExitBg
        $btnPingExit.ForeColor = $t.BtnExitFg
        $lblStatus.ForeColor   = $t.StatusOk
    }

    # 3. Transfers Window
    if ($xferForm) {
        $xferForm.BackColor      = $t.RightColBg
        $xHeader.ForeColor       = $t.TextSecondary
        $txtSearch.BackColor     = $t.InputBg
        $txtSearch.ForeColor     = $t.TextPrimary
        $listView.BackColor      = $t.ConsoleBg
        $listView.ForeColor      = $t.TextPrimary
        $lblXferDetail.ForeColor = $t.TextSecondary
        $btnXferReturn.BackColor = $t.BtnReturnBg
        $btnXferReturn.ForeColor = $t.BtnReturnFg
        $btnXferEdit.BackColor   = $t.BtnEditBg
        $btnXferEdit.ForeColor   = $t.BtnEditFg
        $btnXferExit.BackColor   = $t.BtnExitBg
        $btnXferExit.ForeColor   = $t.BtnExitFg
        $lblXferStatus.ForeColor = $t.StatusOk
    }

    # 4. Knowledge Base Window
    if ($kbForm) {
        $kbForm.BackColor      = $t.RightColBg
        $kbHeader.ForeColor    = $t.TextSecondary
        $txtKbSearch.BackColor = $t.InputBg
        $txtKbSearch.ForeColor = $t.TextPrimary
        $lvKbs.BackColor       = $t.ConsoleBg
        $lvKbs.ForeColor       = $t.TextPrimary
        $lblKbDetail.ForeColor = $t.TextSecondary
        $btnKbReturn.BackColor = $t.BtnReturnBg
        $btnKbReturn.ForeColor = $t.BtnReturnFg
        $btnKbEdit.BackColor   = $t.BtnEditBg
        $btnKbEdit.ForeColor   = $t.BtnEditFg
        $btnKbExit.BackColor   = $t.BtnExitBg
        $btnKbExit.ForeColor   = $t.BtnExitFg
        $lblKbStatus.ForeColor = $t.StatusOk
    }

    # 5. Network Drives Window
    if ($driveForm) {
        $driveForm.BackColor      = $t.RightColBg
        $drHeader.ForeColor       = $t.TextSecondary
        $txtDriveSearch.BackColor = $t.InputBg
        $txtDriveSearch.ForeColor = $t.TextPrimary
        $lvDrives.BackColor       = $t.ConsoleBg
        $lvDrives.ForeColor       = $t.TextPrimary
        $lblDriveDetail.ForeColor = $t.TextSecondary
        $btnDriveReturn.BackColor = $t.BtnReturnBg
        $btnDriveReturn.ForeColor = $t.BtnReturnFg
        $btnDriveEdit.BackColor   = $t.BtnEditBg
        $btnDriveEdit.ForeColor   = $t.BtnEditFg
        $btnDriveExit.BackColor   = $t.BtnExitBg
        $btnDriveExit.ForeColor   = $t.BtnExitFg
        $lblDriveStatus.ForeColor = $t.StatusOk
    }

    # 6. Password Generator Window
    if ($pwdForm) {
        $pwdForm.BackColor            = $t.RightColBg
        $pwdHeader.ForeColor          = $t.TextSecondary
        $lblLength.ForeColor          = $t.TextPrimary
        $numLength.BackColor          = $t.InputBg
        $numLength.ForeColor          = $t.TextPrimary
        $lblTotalInfo.ForeColor       = $t.TextMuted
        $lblPwdHint.ForeColor         = $t.TextMuted
        $txtPassword.BackColor        = $t.ConsoleBg
        $txtPassword.ForeColor        = $t.ConsoleFg
        $lblPhonetic.ForeColor        = $t.TzHdrFg
        $btnFontDown.BackColor        = $t.BtnReturnBg
        $btnFontDown.ForeColor        = $t.BtnReturnFg
        $btnFontUp.BackColor          = $t.BtnReturnBg
        $btnFontUp.ForeColor          = $t.BtnReturnFg
        $lblFontSizeDisplay.ForeColor = $t.TextPrimary
        $btnViewMode.BackColor        = $t.InputBg
        $btnViewMode.ForeColor        = $t.TextSecondary
        $txtPhonetic.BackColor        = $t.InputBg
        $txtPhonetic.ForeColor        = $t.TextPrimary
        $btnRegen.BackColor           = $t.BtnStartBg
        $btnRegen.ForeColor           = $t.BtnStartFg
        $btnPwdReturn.BackColor       = $t.BtnReturnBg
        $btnPwdReturn.ForeColor       = $t.BtnReturnFg
        $btnPwdExit.BackColor         = $t.BtnExitBg
        $btnPwdExit.ForeColor         = $t.BtnExitFg
        $lblPwdStatus.ForeColor       = $t.StatusOk
    }

    if (Get-Command Build-ThemeMenu -ErrorAction SilentlyContinue) {
        Build-ThemeMenu
    }
}

function Cycle-NextTheme {
    $idx = [array]::IndexOf($global:ThemeOrder, $global:CurrentTheme)
    if ($idx -lt 0) { $idx = 0 }
    $nextIdx = ($idx + 1) % $global:ThemeOrder.Length
    Apply-Theme $global:ThemeOrder[$nextIdx]
}

function Toggle-Theme {
    Cycle-NextTheme
}
