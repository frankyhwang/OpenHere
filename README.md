# OpenHere

**A modern, native macOS Finder launcher for terminals, editors, and CLI AI agents.**

English | [简体中文](README.zh-CN.md)

OpenHere is a zero-dependency Swift / SwiftUI successor to OpenInTerminal and Go2Shell — engineered specifically for **macOS 13 – 27**, with first-class multi-terminal menus, native **Rex** support, **Finder toolbar + right-click + menu bar + global hotkey (`⌥⌘T`)**, and one-click **Claude Code / Codex / Gemini CLI** launching.

---

## Why OpenHere?

| Pain Point in Existing Tools | How OpenHere Solves It |
| :--- | :--- |
| **Broken on macOS 26/27** (App Group without Team ID prefix) | Uses `temporary-exception.shared-preference.read-only` + non-sandboxed host app via `openhere://` URL dispatch — works out of the box with local builds & ad-hoc signing. |
| **Single fixed terminal** (no choice in right-click menu) | Both **1-click Default Terminal** AND a full **Open Terminal ▸** submenu with real app icons. |
| **No Rex / WeTERM / Tabby / Otty support** | Auto-detects **Rex** (with native, `rex new`, and `rex window new` modes), iTerm2, Ghostty, Warp, WezTerm, kitty, Alacritty, Tabby, WeTERM, Otty, Hyper, and Terminal.app. |
| **Finder extensions disappear in iCloud Drive / cloud folders** | Built-in **Menu Bar item** + **Global Hotkey (`⌥⌘T`)** reads the frontmost Finder window path — works everywhere including iCloud Drive, OneDrive, and Dropbox. |
| **Command injection risks via malicious folder names** | Strict POSIX single-quote escaping + safe `NSWorkspace` / argv process launching — verified by unit tests. |

---

## Features

- **4 Ways to Trigger**
  - **Finder Toolbar Button** (`View → Customize Toolbar…`): **1-click opens your default terminal directly**, and **`⌥ Option` + Click** opens the full dropdown menu (switchable in Settings or `openhere toolbar-mode`)
  - **Finder Right-Click Menu** (empty space, folder, or selected files; optional single-submenu collapse mode)
  - **Menu Bar Quick Menu** (works in iCloud Drive & cloud File Provider folders)
  - **Global Hotkey (`⌥⌘T`)** & **`openhere` CLI**
- **Auto-Detected Launchers**
  - **Terminals**: Rex, Ghostty, iTerm2, Warp, WezTerm, kitty, Alacritty, Tabby, WeTERM, Otty, Hyper, Terminal
  - **Editors & IDEs**: VS Code, Cursor, Windsurf, Zed, Xcode, CLion, IntelliJ IDEA, PyCharm, WebStorm, GoLand, RustRover, Android Studio, Sublime Text, CodeBuddy CN, Nova, VSCodium
  - **CLI AI Agents**: Claude Code (`claude`), Codex CLI (`codex`), Gemini CLI (`gemini`) — launched directly inside Rex, iTerm2, Ghostty, WezTerm, kitty, or Terminal at the current folder
- **Custom Launchers**: Add any `.app` bundle or custom shell command using safe `{path}`, `{dir}`, `{name}` placeholders
- **Finder Utilities**: New File… (with customizable templates), Copy Path, Copy Name, Go to Parent Folder
- **Native Localization**: Automatically adapts between English and Simplified Chinese

---

## Installation

### Option 1: Homebrew (Recommended)

Compiles natively on your Mac (~10s) — zero Gatekeeper or notarization friction.

```bash
brew install frankyhwang/tap/openhere
openhere enable
```

To upgrade later: `brew update && brew upgrade openhere && openhere enable`  
To uninstall cleanly: `openhere disable && brew uninstall openhere`

### Option 2: Build & Install from Source

Requires macOS 13+ and Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/frankyhwang/OpenHere.git
cd OpenHere
./Scripts/install.sh
```

What `install.sh` does:
1. Compiles `OpenHere.app`, `OpenHereExtension.appex`, and the `openhere` CLI locally (~10 seconds)
2. Installs `OpenHere.app` into `~/Applications/` and `openhere` into `~/.local/bin/`
3. Registers and enables the Finder Sync Extension and launches the Menu Bar app

To add the **Finder Toolbar button**: open Finder → **View → Customize Toolbar…** → drag **OpenHere** onto the toolbar.

---

## CLI Usage

```bash
openhere doctor                         # Verify extension status & detected apps
openhere list                           # List all detected terminals, editors & AI agents
openhere default rex                    # Set default terminal (rex, iterm, ghostty, terminal, auto)
openhere rex-mode new_window            # Rex mode: app_native | new_session | new_window
openhere open . --with claude           # Launch Claude Code in current directory
openhere settings                       # Open SwiftUI Settings window
openhere disable                        # Disable Finder extension
```

---

## Architecture

```text
FinderSync Extension (Sandboxed)        OpenHere.app (Non-Sandboxed Host)
  ├── Right-click & Toolbar menus         ├── openhere:// URL Router
  ├── Reads dev.openhere.app prefs  ───▶  ├── Process / NSWorkspace / AppleScript Executor
  └── Copy Path / Copy Name inline        ├── Menu Bar + Global Hotkey (⌥⌘T)
                                          ├── New File Panel & SwiftUI Settings
                                          └── Login-Shell PATH & App Auto-Detector
```

---

## Testing

```bash
swift test
```

## License

[MIT](LICENSE)
