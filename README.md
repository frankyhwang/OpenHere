<p align="center">
  <img src="docs/icon.png" width="112" height="112" alt="OpenHere Icon" />
</p>

<h1 align="center">OpenHere</h1>

<p align="center">
  <strong>A modern, native macOS Finder launcher for terminals, editors, and CLI AI agents.</strong>
</p>

<p align="center">
  English | <a href="README.zh-CN.md">简体中文</a>
</p>

OpenHere is a zero-dependency Swift / SwiftUI successor to OpenInTerminal and Go2Shell — engineered specifically for **macOS 13 – 27**, with first-class multi-terminal menus, native **Rex** support, **Finder toolbar + right-click + menu bar + global hotkey (`⌥⌘T`)**, and one-click **Claude Code / Codex / Grok / Gemini CLI** launching.

---

## Why OpenHere?

| Pain Point in Existing Tools | How OpenHere Solves It |
| :--- | :--- |
| **Broken on macOS 26/27** (App Group without Team ID prefix & hidden menu icons) | Uses `temporary-exception.shared-preference.read-only` + non-sandboxed host app via `openhere://` URL dispatch, and opts into macOS 27's `NSMenuItem` image visibility API — works out of the box with local builds & ad-hoc signing. |
| **Single fixed terminal** (no choice in right-click menu) | Both **1-click Default Terminal** AND a full **Open Terminal ▸** submenu with real app icons and official AI agent brand icons. |
| **No Rex / WeTERM / Tabby / Otty support** | Auto-detects **Rex** (with native, `rex new`, and `rex window new` modes), iTerm2, Ghostty, Warp, WezTerm, kitty, Alacritty, Tabby, WeTERM, Otty, Hyper, and Terminal.app. |
| **Finder extensions disappear in iCloud Drive / cloud folders** | Built-in **Menu Bar item** + **Global Hotkey (`⌥⌘T`)** reads the frontmost Finder window path — works everywhere including iCloud Drive, OneDrive, and Dropbox. |
| **Command injection risks via malicious folder names** | Strict POSIX single-quote escaping + safe `NSWorkspace` / argv process launching — verified by unit tests. |

---

## Features

- **4 Ways to Trigger**
  - **Finder Toolbar Button** (`View → Customize Toolbar…`): **1-click opens your default terminal directly**, and **`⌥ Option` + Click** opens the full dropdown menu (switchable in Settings or `openhere toolbar-mode`)
  - **Finder Right-Click Menu** (empty space, folder, or selected files; optional single-submenu collapse mode)
  - **Menu Bar Quick Menu** (works in iCloud Drive & cloud File Provider folders, with full app & AI agent icons on macOS 13 – 27)
  - **Global Hotkey (`⌥⌘T`)** & **`openhere` CLI**
- **Auto-Detected Launchers with Official Icons**
  - **Terminals**: Rex, Ghostty, iTerm2, Warp, WezTerm, kitty, Alacritty, Tabby, WeTERM, Otty, Hyper, Terminal
  - **Editors & IDEs**: VS Code, Cursor, Windsurf, Zed, Xcode, CLion, IntelliJ IDEA, PyCharm, WebStorm, GoLand, RustRover, Android Studio, Sublime Text, CodeBuddy CN, Nova, VSCodium
  - **CLI AI Agents**: Claude Code (`claude`), Codex CLI (`codex`), Grok CLI (`grok`), Gemini CLI (`gemini`), Cursor Agent (`cursor-agent`), OpenCode (`opencode`), Aider (`aider`), Goose (`goose`), Amp (`amp`), Qwen Code (`qwen`), Kimi CLI (`kimi`), Factory Droid (`droid`), GitHub Copilot CLI (`copilot`) — with bundled official brand icons, launched directly inside Rex, iTerm2, Ghostty, WezTerm, kitty, or Terminal at the current folder
- **Extensible AI Agents & Custom Launchers**: Register any new CLI AI agent via Settings or `openhere agent add "My Agent" "my-agent --fast"`, add any `.app` bundle or custom shell command using safe `{path}`, `{dir}`, `{name}` placeholders, or edit `~/.config/openhere/config.json` directly (auto-synced)
- **Finder Utilities**: New File… (with customizable templates), Copy Path, Copy Name, Go to Parent Folder
- **English & Simplified Chinese UI**: Full localization across menus, Settings, and dialogs — follows macOS language by default, or switch manually between **Follow System**, **English**, and **简体中文** in Settings or via `openhere language`
- **Launch at Login**: Enabled by default via macOS's native Login Item API (`SMAppService.mainApp`), so **OpenHere** appears directly under **System Settings → General → Login Items & Extensions → Open at Login**; stays in sync with System Settings and can be toggled anytime in Settings or via `openhere autostart`

---

## Installation

### Option 1: Homebrew (Recommended)

Compiles natively on your Mac (~10s) — zero Gatekeeper or notarization friction.

```bash
brew install frankyhwang/tap/openhere
openhere enable
```

`openhere enable` registers and activates the Finder Sync Extension, configures Launch at Login (if enabled), and starts the Menu Bar app.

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
3. Registers and enables the Finder Sync Extension, configures Launch at Login, and launches the Menu Bar app

To add the **Finder Toolbar button**: open Finder → **View → Customize Toolbar…** → drag **OpenHere** onto the toolbar.

---

## CLI Usage

```bash
openhere doctor                         # Verify extension, Launch at Login & detected apps
openhere list [--json] [--cached]       # List detected terminals, editors & AI agents (supports JSON output)
openhere finder-path                    # Print active Finder folder/selection path (works in iCloud Drive)
openhere refresh                        # Sync ~/.config/openhere/config.json & rescan newly installed tools
openhere agent list                     # List built-in & custom CLI AI agents
openhere agent add "My Agent" my-cli    # Register a new CLI AI agent (supports extra flags too)
openhere agent remove my-cli            # Remove a custom CLI AI agent
openhere default rex                    # Set default terminal (rex, iterm, ghostty, terminal, auto)
openhere rex-mode new_window            # Rex mode: app_native | new_session | new_window
openhere toolbar-mode direct            # Toolbar click: direct (⌥+Click for menu) | menu
openhere language system                # UI language: system | en | zh-Hans
openhere autostart on                   # Toggle Launch at Login: on | off
openhere open . --with grok             # Launch Grok CLI in current directory
openhere settings                       # Open SwiftUI Settings window
openhere disable                        # Disable Finder extension & remove Login Item
```

---

## Raycast Integration

OpenHere includes a first-party Raycast Extension under [`raycast-extension/`](raycast-extension/) and shorthand `openhere://` deeplinks for keyboard-first workflows:

- **Raycast Extension** (5 commands: **Open Finder Folder With…**, **Open AI Agent Here**, **Open in Default Terminal**, **New File in Finder**, **Configure OpenHere**) — shares the exact same config, native `.app` icons, and official AI agent brand icons with OpenHere.
  ```bash
  cd raycast-extension
  npm install && npm run dev   # Registers in Raycast (you can press Ctrl+C after "built extension successfully")
  ```
- **Raycast Quicklinks** (zero setup): bind hotkeys or Quicklinks directly to:
  - `openhere://launch` — open default terminal at active Finder folder
  - `openhere://launch?id=claude` — launch Claude Code at active Finder folder
  - `openhere://launch?id=grok` — launch Grok CLI at active Finder folder
  - `openhere://new-file` — open New File sheet at active Finder folder
  - `openhere://settings` — open OpenHere Settings

---

## Architecture

```text
FinderSync Extension (Sandboxed)        OpenHere.app (Non-Sandboxed Host)
  ├── Right-click & Toolbar menus         ├── openhere:// URL Router
  ├── Reads dev.openhere.app prefs  ───▶  ├── Process / NSWorkspace / AppleScript Executor
  └── Copy Path / Copy Name inline        ├── Menu Bar + Global Hotkey (⌥⌘T)
                                          ├── New File Panel & SwiftUI Settings (EN / 简体中文)
                                          ├── Native Login Item (SMAppService.mainApp)
                                          └── Login-Shell PATH & App Auto-Detector
```

---

## Testing

```bash
swift test
```

## License

[MIT](LICENSE)
