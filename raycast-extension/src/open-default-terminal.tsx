import { closeMainWindow, open, showHUD, showToast, Toast } from "@raycast/api";
import * as path from "node:path";
import { buildLaunchUrl, resolveActiveFinderTarget, resolveCliPath } from "./lib/openhere";

export default async function OpenDefaultTerminalCommand() {
  if (!resolveCliPath()) {
    await showToast({
      style: Toast.Style.Failure,
      title: "OpenHere is not installed",
      message: "Install via: brew install frankyhwang/tap/openhere && openhere enable",
    });
    return;
  }

  try {
    const target = await resolveActiveFinderTarget();
    const url = buildLaunchUrl("default-terminal", target.path);
    await open(url);
    await closeMainWindow();
    const label = target.path ? path.basename(target.path) || target.path : "active Finder folder";
    await showHUD(`Opened ${label} in Default Terminal`);
  } catch (err) {
    await showToast({
      style: Toast.Style.Failure,
      title: "Failed to open terminal",
      message: err instanceof Error ? err.message : String(err),
    });
  }
}
