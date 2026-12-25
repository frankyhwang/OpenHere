<p align="center">
  <img src="docs/icon.png" width="112" height="112" alt="OpenHere 图标" />
</p>

<h1 align="center">OpenHere</h1>

<p align="center">
  <strong>现代原生 macOS Finder 启动器 —— 一键在终端、编辑器或 CLI AI Agent 中打开当前目录。</strong>
</p>

<p align="center">
  <a href="README.md">English</a> | 简体中文
</p>

OpenHere 是一款零第三方依赖的纯 Swift / SwiftUI 开源工具，作为 OpenInTerminal 与 Go2Shell 的现代继任者，原生适配 **macOS 13 – 27**，提供多终端子菜单、**Rex 深度集成**、**Finder 工具栏 + 右键菜单 + 菜单栏 + 全局快捷键 (`⌥⌘T`)**，以及 **Claude Code / Codex / Grok / Gemini CLI** 一键拉起。

---

## 为什么做 OpenHere？

- **彻底解决 macOS 26/27 兼容性问题**：不依赖需要 Apple Team ID 前缀的 App Group，采用沙盒扩展只读共享配置 + `openhere://` URL 调度非沙盒宿主执行；并完整适配 macOS 27 的菜单图标显示策略，本地编译 / 临时签名即可稳定保存配置与正常展示菜单栏及 Finder 图标。
- **同时提供「一键默认终端」与「多终端二级菜单」**：不再局限于单一终端，右键、工具栏或状态栏随时按需切换 Rex、iTerm2、Ghostty、Tabby、WeTERM、Otty、Terminal 等，并展示真实应用图标与官方 AI Agent 品牌图标。
- **一等公民级 Rex 支持**：自动识别 `Rex.app` 与 `rex` CLI，支持原生打开 (`app_native`)、新建会话 (`rex new --cwd`)、新建标签页 (`rex window new --cwd`) 三种模式，并支持直接在 Rex 中拉起 Claude Code / Codex / Grok / Gemini CLI。
- **补齐 iCloud Drive / 网盘目录短板**：通过菜单栏入口与全局快捷键 (`⌥⌘T`) 读取当前 Finder 窗口路径，在 iCloud Drive、OneDrive、Dropbox 等系统限制 FinderSync 的目录中同样可用。
- **防御路径命令注入**：全部路径参数均采用严格的 POSIX 单引号转义与 `argv` 直传，并附带单元测试覆盖。

---

## 核心功能

- **四大入口**：
  - **Finder 工具栏按钮**：**左键单击直接打开默认终端**，按住 **`⌥ Option` + 点击** 展开完整操作菜单（可在设置或 `openhere toolbar-mode` 随时切换为默认展开菜单）
  - **Finder 右键菜单**、**菜单栏快捷菜单**（完整适配 macOS 13 – 27 图标显示）、**全局快捷键 (`⌥⌘T`)** + **`openhere` CLI**
- **自动识别与官方图标**：
  - **终端**：Rex、Ghostty、iTerm2、Warp、WezTerm、kitty、Alacritty、Tabby、WeTERM、Otty、Hyper、Terminal
  - **编辑器 / IDE**：VS Code、Cursor、Windsurf、Zed、Xcode、CLion、IntelliJ IDEA、PyCharm、WebStorm、GoLand、RustRover、Android Studio、Sublime Text、CodeBuddy CN、Nova、VSCodium
  - **CLI AI Agents**：Claude Code (`claude`)、Codex CLI (`codex`)、Grok CLI (`grok`)、Gemini CLI (`gemini`)、Cursor Agent (`cursor-agent`)、OpenCode (`opencode`)、Aider (`aider`)、Goose (`goose`)、Amp (`amp`)、Qwen Code (`qwen`)、Kimi CLI (`kimi`)、Factory Droid (`droid`)、GitHub Copilot CLI (`copilot`)，内置官方品牌图标
- **可扩展 AI Agent 与自定义启动器**：在设置面板或用 `openhere agent add "名称" "命令"` 一键注册任意新 AI CLI（支持带启动参数，自动归类到「打开 AI Agent ▸」子菜单）；也支持添加任意 `.app` 或自定义 Shell 命令（安全占位符 `{path}`、`{dir}`、`{name}`），并支持直接编辑 `~/.config/openhere/config.json` 自动双向同步
- **高频文件工具**：新建文件（含模板）、复制路径、复制名称、前往上级文件夹
- **中英文双语界面**：菜单、设置面板、新建文件弹窗与状态提示均完整支持 **English / 简体中文**，默认跟随 macOS 系统语言，也可在设置面板或通过 `openhere language` 手动切换
- **开机自动启动**：默认开启，使用 macOS 原生登录项 API（`SMAppService.mainApp`），会直接以 **OpenHere** 出现在 **系统设置 → 通用 → 登录项与扩展 → 登录时打开** 列表中，与系统设置保持双向同步；可在设置面板、系统设置或 `openhere autostart` 随时开关

---

## 安装与启用

### 方式一：Homebrew 一键安装（推荐）

自动拉取源码并在本机编译（约 10 秒），彻底绕开 macOS Gatekeeper 未公证弹窗拦截：

```bash
brew install frankyhwang/tap/openhere
openhere enable
```

`openhere enable` 会自动注册并启用 Finder 扩展、配置开机自启（当配置开启时），并启动菜单栏常驻应用。

后续升级：`brew update && brew upgrade openhere && openhere enable`  
彻底卸载：`openhere disable && brew uninstall openhere`

### 方式二：源码编译安装

需要 macOS 13+ 及 Xcode Command Line Tools：

```bash
git clone https://github.com/frankyhwang/OpenHere.git
cd OpenHere
./Scripts/install.sh
```

添加 **Finder 工具栏按钮**：在 Finder 中点击顶部菜单 **显示 → 自定义工具栏…**，将 **OpenHere** 拖入工具栏即可。

---

## CLI 常用命令

```bash
openhere doctor                         # 检查扩展状态、开机自启与本机识别到的工具
openhere list [--json] [--cached]       # 查看检测到的终端、编辑器与 AI Agent（支持 JSON 输出）
openhere finder-path                    # 输出当前 Finder 目录或选中路径（支持 iCloud Drive）
openhere refresh                        # 同步 config.json 并重新扫描新安装的终端/编辑器/AI CLI
openhere agent list                     # 查看内置与自定义 AI Agent
openhere agent add "My Agent" my-cli    # 注册新的 CLI AI Agent（支持带参数命令）
openhere agent remove my-cli            # 删除自定义 AI Agent
openhere default rex                    # 设置默认终端（rex / iterm / ghostty / terminal / auto）
openhere rex-mode new_window            # 切换 Rex 模式：app_native | new_session | new_window
openhere toolbar-mode direct            # 切换工具栏点击：direct（按 ⌥ 展菜单）| menu
openhere language system                # 切换界面语言：system（跟随系统）| en | zh-Hans
openhere autostart on                   # 开关开机自启：on | off
openhere open . --with grok             # 在当前目录直接拉起 Grok CLI
openhere settings                       # 打开图形化设置窗口
openhere disable                        # 禁用 Finder 扩展并移除开机自启
```

---

## Raycast 联动

OpenHere 内置完整的 Raycast 扩展（位于 [`raycast-extension/`](raycast-extension/)），同时支持精简 `openhere://` Quicklink 协议，实现鼠标流 + 键盘流共用同一套配置：

- **Raycast 扩展**（内置 5 个命令：**Open Finder Folder With…**、**Open AI Agent Here**、**Open in Default Terminal**、**New File in Finder**、**Configure OpenHere**），完整复用 OpenHere 的配置、真实 `.app` 图标与官方 AI Agent 品牌图标：
  ```bash
  cd raycast-extension
  npm install && npm run dev   # 注册到本地 Raycast（提示 built extension successfully 后按 Ctrl+C 退出即可保留）
  ```
- **Raycast Quicklinks**（免插件直连）：可直接绑定快捷键或创建 Quicklink：
  - `openhere://launch` — 用默认终端打开当前 Finder 目录
  - `openhere://launch?id=claude` — 在当前 Finder 目录拉起 Claude Code
  - `openhere://launch?id=grok` — 在当前 Finder 目录拉起 Grok CLI
  - `openhere://new-file` — 在当前 Finder 目录弹出新建文件面板
  - `openhere://settings` — 打开 OpenHere 设置窗口

---

## 运行单元测试

```bash
swift test
```

## 开源协议

[MIT](LICENSE)
