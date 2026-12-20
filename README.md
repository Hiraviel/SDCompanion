# SD Companion

A lightweight, always-at-hand companion panel for Service Desk agents. Press **F8** anywhere and a small floating panel appears next to your mouse cursor with your ticket templates, timezone clocks, and one-click tools — no alt-tabbing, no digging through docs.

## What it does

- **Ticket templates** — your most-used responses one click away, refreshed from cache every time the panel opens.
- **Timezone clocks** — live clocks for the zones you support, so you always know what time it is on the other side.
- **Ping** — quick connectivity checks without opening a terminal, with outage polling.
- **Transfers** — searchable list of transfer targets; click a row to copy the destination.
- **Knowledge Base** — searchable KB list; click a row to copy the KB number.
- **Network drives** — searchable drive list; click a row to copy the UNC path.
- **Quick Links & Portals** — searchable list of the portals you open every shift; click to launch.
- **Commands** — searchable library of the commands you run most; click to copy, ready to paste.
- **Timer** — a small shift timer for breaks, callbacks, and SLA watches.
- **Password generator** — one-click temporary passwords.
- **Themes** — 10 built-in skins. Double-click the panel to cycle, right-click to pick one. Your choice is saved in `data/theme.cfg`.
- **System tray fallback** — if F8 is captured by VDI/RDP, toggle the panel from the tray icon instead.

## Quick start

Requirements: Windows 10/11 with Windows PowerShell 5.1 and .NET Framework (WinForms is built in).

1. Clone or download this repository.
2. Double-click `01-START.vbs` — it launches the companion hidden in the background. (`01-START.cmd` does the same from a console; `00-CREATE-SHORTCUT.ps1` creates a desktop shortcut.)
3. Press **F8** to show or hide the panel. Press **F8** again while a sub-window is open to close it.
4. Click the Exit button (or close from any sub-window) to quit cleanly.

Or run it directly from PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\companion.ps1
```

## Make it yours

Everything personal lives in `data/` as plain text — edit the files, reopen the panel, done:

```
data/
├── templates.md     # Ticket templates
├── templates.cfg    # Template settings
├── transfers.txt    # Transfer targets
├── kbs.txt          # Knowledge base numbers
├── drives.txt       # Network drives (UNC paths)
├── links.txt        # Quick links & portals
├── commands.txt     # Command library
├── timer.cfg        # Timer settings
└── theme.cfg        # Saved theme name
```

## How it works

- A single instance is enforced with a named mutex — launching it twice shows a friendly notice instead of a second copy.
- The **F8** hotkey is registered globally through the Win32 API, so it works while any application is focused. A system tray icon covers the cases where a remote session captures the key.
- The panel parks itself next to the mouse cursor and stays inside the visible screen area.
- When hidden, the process trims its working set to stay light on memory.
- Template, transfer, KB, drive, link, and command data is cached locally and refreshed on open, so the panel is fast even on a busy shift.

## Project structure

```
SDCompanion/
├── 00-CREATE-SHORTCUT.ps1  # Creates a desktop shortcut
├── 01-START.vbs            # Silent launcher (double-click to start)
├── 01-START.cmd            # Console launcher
├── companion.ps1           # Master orchestrator: hotkey, tray, navigation, exit
├── core/
│   ├── Win32.ps1           # Win32 API: global hotkey receiver
│   ├── Memory.ps1          # Working-set trimming
│   ├── Clipboard.ps1       # Clipboard helpers
│   ├── Cache.ps1           # Local data caching
│   ├── Logger.ps1          # Local logging
│   ├── Security.ps1        # Password generation helpers
│   └── Theme.ps1           # Theme engine (10 skins)
├── ui/
│   ├── Controls.ps1        # Shared UI helpers
│   ├── MainForm.ps1        # Main panel: templates + timezone clocks
│   ├── LookupForm.ps1      # Shared searchable-list window
│   ├── PingForm.ps1        # Ping tool
│   ├── TransfersForm.ps1   # Transfer targets
│   ├── KbsForm.ps1         # Knowledge base numbers
│   ├── DrivesForm.ps1      # Network drives (UNC paths)
│   ├── CommandsForm.ps1    # Command library
│   ├── TimerForm.ps1       # Shift timer
│   └── PasswordForm.ps1    # Password generator
└── data/                   # Your templates and lists (plain text)
```

## Notes

- Built with AI-assisted PowerShell scripting as a personal productivity tool for daily Service Desk work.
- Your templates and lists are yours — the tool keeps everything local and sends nothing anywhere.
- If F8 does not respond, check Task Manager for a stuck `powershell.exe` process, end it, and launch again.
