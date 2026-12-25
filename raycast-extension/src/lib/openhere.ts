import { closeMainWindow, getPreferenceValues, getSelectedFinderItems, open, showHUD } from "@raycast/api";
import { execFile } from "node:child_process";
import * as fs from "node:fs";
import * as os from "node:os";
import * as path from "node:path";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);

export type LauncherCategory = "terminal" | "editor" | "agent" | "custom";

export interface OpenHereLauncher {
  id: string;
  name: string;
  category: LauncherCategory;
  enabled: boolean;
  isDefault: boolean;
  isBuiltin: boolean;
  appPath?: string;
  cliPath?: string;
  cliBinary?: string;
  commandTemplate?: string;
  iconPath?: string;
  iconIsTemplate: boolean;
}

export interface OpenHereState {
  version: string;
  defaultTerminalID?: string;
  rexLaunchMode: "app_native" | "new_session" | "new_window";
  toolbarClickMode: "direct" | "menu";
  language: "system" | "en" | "zh-Hans";
  launchAtLogin: boolean;
  appBundlePath?: string;
  launchers: OpenHereLauncher[];
}

export interface TargetResolution {
  path: string | null;
  source: "selection" | "finder" | "fallback";
}

export type CliAvailability =
  | { status: "ok"; cliPath: string }
  | { status: "not-installed" };

export class OpenHereNotInstalledError extends Error {
  constructor() {
    super("OpenHere CLI not found. Install via Homebrew: brew install frankyhwang/tap/openhere && openhere enable");
    this.name = "OpenHereNotInstalledError";
  }
}

export class OpenHereUpgradeRequiredError extends Error {
  constructor(message?: string) {
    super(message ?? "Please upgrade OpenHere to v0.2.6 or later: brew update && brew upgrade openhere && openhere enable");
    this.name = "OpenHereUpgradeRequiredError";
  }
}

interface ExtensionPreferences {
  showDisabledLaunchers?: boolean;
  cliPath?: string;
}

export function getExtensionPreferences(): ExtensionPreferences {
  return getPreferenceValues<ExtensionPreferences>();
}

function expandTilde(input: string): string {
  if (input === "~") return os.homedir();
  if (input.startsWith("~/")) {
    return path.join(os.homedir(), input.slice(2));
  }
  return input;
}

export function shortenHome(filePath: string): string {
  const home = os.homedir();
  if (filePath === home) return "~";
  if (filePath.startsWith(home + "/")) {
    return "~" + filePath.slice(home.length);
  }
  return filePath;
}

export function resolveCliPath(): string | null {
  const prefs = getExtensionPreferences();
  const candidates: string[] = [];

  if (prefs.cliPath && prefs.cliPath.trim().length > 0) {
    candidates.push(expandTilde(prefs.cliPath.trim()));
  }

  candidates.push(
    "/opt/homebrew/bin/openhere",
    "/usr/local/bin/openhere",
    path.join(os.homedir(), ".local/bin/openhere"),
  );

  for (const candidate of candidates) {
    try {
      fs.accessSync(candidate, fs.constants.X_OK);
      return candidate;
    } catch {
      // try next candidate
    }
  }

  return null;
}

export async function runOpenHereCli(args: string[], timeoutMs = 8000): Promise<string> {
  const cli = resolveCliPath();
  if (!cli) {
    throw new OpenHereNotInstalledError();
  }
  const { stdout } = await execFileAsync(cli, args, {
    timeout: timeoutMs,
    maxBuffer: 2 * 1024 * 1024,
  });
  return stdout;
}

export async function fetchOpenHereState(options?: { rescan?: boolean }): Promise<OpenHereState> {
  const args = options?.rescan ? ["list", "--json"] : ["list", "--json", "--cached"];
  const raw = await runOpenHereCli(args, options?.rescan ? 15000 : 5000);
  const trimmed = raw.trim();
  if (!trimmed.startsWith("{")) {
    throw new OpenHereUpgradeRequiredError(
      "Installed openhere CLI does not support --json yet. Upgrade with: brew update && brew upgrade openhere && openhere enable",
    );
  }
  try {
    return JSON.parse(trimmed) as OpenHereState;
  } catch {
    throw new OpenHereUpgradeRequiredError("Failed to parse JSON from openhere list --json.");
  }
}

export async function resolveActiveFinderTarget(): Promise<TargetResolution> {
  try {
    const selected = await getSelectedFinderItems();
    if (selected.length > 0 && selected[0].path) {
      return { path: selected[0].path, source: "selection" };
    }
  } catch {
    // Finder may not be frontmost or has no selection; fall through to OpenHere FinderBridge
  }

  try {
    const output = await runOpenHereCli(["finder-path"], 3000);
    const detected = output.trim();
    if (detected.length > 0) {
      return { path: detected, source: "finder" };
    }
  } catch {
    // Fallback to OpenHere.app's own active Finder resolution
  }

  return { path: null, source: "fallback" };
}

export function resolveDirectoryForTarget(targetPath: string | null): string {
  if (!targetPath) return os.homedir();
  try {
    const stat = fs.statSync(targetPath);
    if (stat.isDirectory()) return targetPath;
    return path.dirname(targetPath);
  } catch {
    return path.dirname(targetPath);
  }
}

export function buildLaunchUrl(launcherID: string, targetPath?: string | null): string {
  const params = new URLSearchParams();
  params.set("id", launcherID);
  if (targetPath && targetPath.length > 0) {
    params.set("path", targetPath);
  }
  return `openhere://launch?${params.toString()}`;
}

export function buildNewFileUrl(dir?: string | null): string {
  if (dir && dir.length > 0) {
    const params = new URLSearchParams();
    params.set("dir", dir);
    return `openhere://new-file?${params.toString()}`;
  }
  return "openhere://new-file";
}

export async function launchWithOpenHere(
  launcherID: string,
  launcherName: string,
  targetPath?: string | null,
): Promise<void> {
  const url = buildLaunchUrl(launcherID, targetPath);
  await open(url);
  await closeMainWindow();
  const folderLabel = targetPath ? path.basename(targetPath) || targetPath : "active Finder folder";
  await showHUD(`Opened ${folderLabel} in ${launcherName}`);
}

export function getLauncherKeywords(item: OpenHereLauncher): string[] {
  const kw = new Set<string>([item.id, item.category]);
  if (item.cliBinary) kw.add(item.cliBinary);

  const categoryAliases: Record<LauncherCategory, string[]> = {
    terminal: ["term", "shell", "console", "terminal"],
    editor: ["ide", "code", "editor"],
    agent: ["ai", "agent", "llm", "cli"],
    custom: ["custom", "command", "script"],
  };
  for (const alias of categoryAliases[item.category]) {
    kw.add(alias);
  }

  const extra: Record<string, string[]> = {
    claude: ["cc", "anthropic", "claude code"],
    codex: ["openai", "gpt"],
    grok: ["xai"],
    gemini: ["google"],
    "cursor-agent": ["cursor"],
    vscode: ["code", "vs code"],
    iterm: ["iterm2"],
    rex: ["rex"],
    ghostty: ["ghost"],
    copilot: ["github", "gh"],
    qwen: ["alibaba", "qwen code"],
    kimi: ["moonshot"],
  };
  for (const alias of extra[item.id] ?? []) {
    kw.add(alias);
  }

  return Array.from(kw);
}
