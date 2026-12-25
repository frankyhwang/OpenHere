# OpenHere for Raycast

Control [OpenHere](https://github.com/frankyhwang/OpenHere) from Raycast — open the active Finder folder (or selected files, including iCloud Drive) in any detected terminal (**Rex**, **Ghostty**, **iTerm2**, **Warp**, **WezTerm**, **Tabby**, **WeTERM**, **Otty**, **Terminal**…), editor (**Cursor**, **VS Code**, **Zed**, **Xcode**, **JetBrains**…), or CLI AI agent (**Claude Code**, **Codex**, **Grok**, **Gemini**, **Cursor Agent**, plus custom agents).

## Prerequisites

Install OpenHere via Homebrew:

```bash
brew install frankyhwang/tap/openhere
openhere enable
```

## Commands

- **Open Finder Folder With…** — Fuzzy-search all terminals, CLI AI agents, editors, and custom launchers with native app icons and official AI brand icons.
- **Open AI Agent Here** — Dedicated launcher for CLI AI agents, with inline actions to add or remove custom agents.
- **Open in Default Terminal** — No-view command for instant launching (great with a Raycast alias or hotkey).
- **New File in Finder** — Create a file from templates directly inside the active Finder folder and optionally open it in your editor.
- **Configure OpenHere** — Switch default terminal, Rex launch mode, toolbar click behavior, UI language, or Launch at Login without leaving Raycast.

## Quicklinks (Optional)

OpenHere also supports shorthand `openhere://` URLs that automatically target the active Finder folder:

- `openhere://launch` — Open default terminal
- `openhere://launch?id=claude` — Launch Claude Code
- `openhere://launch?id=grok` — Launch Grok CLI
- `openhere://launch?id=cursor` — Open in Cursor
- `openhere://new-file` — Open native New File sheet
- `openhere://settings` — Open OpenHere Settings

## Local Installation & Development

```bash
cd raycast-extension
npm install
npm run dev
```

Wait for `ready - built extension successfully` (this registers OpenHere in Raycast), then press `Ctrl+C` — the extension remains installed and usable in Raycast.
