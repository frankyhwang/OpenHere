import { Color, Icon, Image } from "@raycast/api";
import * as fs from "node:fs";
import { LauncherCategory, OpenHereLauncher } from "./openhere";

export function iconForCategory(category: LauncherCategory): Icon {
  switch (category) {
    case "terminal":
      return Icon.Terminal;
    case "editor":
      return Icon.Code;
    case "agent":
      return Icon.Stars;
    case "custom":
      return Icon.Bolt;
  }
}

export function iconForLauncher(item: OpenHereLauncher): Image.ImageLike {
  if (item.appPath && fs.existsSync(item.appPath)) {
    return { fileIcon: item.appPath };
  }

  if (item.iconPath && fs.existsSync(item.iconPath)) {
    return item.iconIsTemplate
      ? { source: item.iconPath, tintColor: Color.PrimaryText }
      : { source: item.iconPath };
  }

  return {
    source: iconForCategory(item.category),
    tintColor: item.category === "agent" ? Color.Blue : Color.SecondaryText,
  };
}
