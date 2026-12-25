import { Action, ActionPanel, Color, Icon, Keyboard, List, open, showToast, Toast } from "@raycast/api";
import { useMemo, useState } from "react";
import { iconForLauncher } from "./lib/icons";
import {
  buildLaunchUrl,
  getExtensionPreferences,
  getLauncherKeywords,
  LauncherCategory,
  launchWithOpenHere,
  OpenHereLauncher,
  runOpenHereCli,
  shortenHome,
} from "./lib/openhere";
import { SetupGuide } from "./lib/SetupGuide";
import { useOpenHereData } from "./lib/useOpenHereData";

type CategoryFilter = "all" | LauncherCategory;

const SECTION_ORDER: { category: LauncherCategory; title: string }[] = [
  { category: "terminal", title: "Terminals" },
  { category: "agent", title: "CLI AI Agents" },
  { category: "editor", title: "Editors & IDEs" },
  { category: "custom", title: "Custom Launchers" },
];

export default function OpenWithCommand() {
  const { state, target, isLoading, errorKind, errorMessage, reload, rescan } = useOpenHereData();
  const [filter, setFilter] = useState<CategoryFilter>("all");
  const { showDisabledLaunchers } = getExtensionPreferences();

  const grouped = useMemo(() => {
    if (!state) return [];
    return SECTION_ORDER.filter((sec) => filter === "all" || sec.category === filter)
      .map((sec) => {
        const items = state.launchers
          .filter((item) => item.category === sec.category && (showDisabledLaunchers || item.enabled))
          .sort((a, b) => {
            if (a.isDefault !== b.isDefault) return a.isDefault ? -1 : 1;
            if (a.enabled !== b.enabled) return a.enabled ? -1 : 1;
            return 0;
          });
        return { ...sec, items };
      })
      .filter((sec) => sec.items.length > 0);
  }, [state, filter, showDisabledLaunchers]);

  const targetDisplay = target.path ? shortenHome(target.path) : "Active Finder Folder";
  const defaultTerminalName = useMemo(() => {
    if (!state) return undefined;
    return state.launchers.find((l) => l.isDefault)?.name;
  }, [state]);

  async function handleSetDefaultTerminal(item: OpenHereLauncher) {
    const toast = await showToast({ style: Toast.Style.Animated, title: `Setting default terminal to ${item.name}…` });
    try {
      await runOpenHereCli(["default", item.id]);
      await reload();
      toast.style = Toast.Style.Success;
      toast.title = `Default terminal set to ${item.name}`;
    } catch (err) {
      toast.style = Toast.Style.Failure;
      toast.title = "Failed to set default terminal";
      toast.message = err instanceof Error ? err.message : String(err);
    }
  }

  return (
    <List
      isLoading={isLoading}
      searchBarPlaceholder={`Open ${targetDisplay} with…`}
      searchBarAccessory={
        <List.Dropdown
          tooltip="Filter by Category"
          value={filter}
          onChange={(v) => setFilter(v as CategoryFilter)}
        >
          <List.Dropdown.Item title="All Launchers" value="all" icon={Icon.AppWindowGrid2x2} />
          <List.Dropdown.Item title="Terminals" value="terminal" icon={Icon.Terminal} />
          <List.Dropdown.Item title="CLI AI Agents" value="agent" icon={Icon.Stars} />
          <List.Dropdown.Item title="Editors & IDEs" value="editor" icon={Icon.Code} />
          <List.Dropdown.Item title="Custom Launchers" value="custom" icon={Icon.Bolt} />
        </List.Dropdown>
      }
    >
      {errorKind ? (
        <SetupGuide reason={errorKind} errorMessage={errorMessage} onRetry={() => void reload()} />
      ) : (
        grouped.map((section) => (
          <List.Section
            key={section.category}
            title={section.title}
            subtitle={section.category === "terminal" && target.path ? targetDisplay : undefined}
          >
            {section.items.map((item) => {
              const accessories: List.Item.Accessory[] = [];
              if (item.isDefault) {
                accessories.push({ tag: { value: "Default", color: Color.Green } });
              }
              if (!item.isBuiltin) {
                accessories.push({ tag: { value: "Custom", color: Color.Purple } });
              }
              if (!item.enabled) {
                accessories.push({ tag: { value: "Disabled", color: Color.SecondaryText } });
              }
              if (item.category === "agent" && defaultTerminalName) {
                accessories.push({ text: `in ${defaultTerminalName}` });
              }

              const subtitle =
                item.commandTemplate ??
                (item.cliBinary && item.category === "agent" ? item.cliBinary : undefined);

              return (
                <List.Item
                  key={item.id}
                  icon={iconForLauncher(item)}
                  title={item.name}
                  subtitle={subtitle}
                  keywords={getLauncherKeywords(item)}
                  accessories={accessories}
                  actions={
                    <ActionPanel>
                      <ActionPanel.Section title="Launch">
                        <Action
                          title={`Open in ${item.name}`}
                          icon={Icon.ArrowRightCircle}
                          onAction={() => void launchWithOpenHere(item.id, item.name, target.path)}
                        />
                        {item.category === "terminal" && !item.isDefault && (
                          <Action
                            title="Set as Default Terminal"
                            icon={Icon.Star}
                            shortcut={{ modifiers: ["cmd"], key: "d" }}
                            onAction={() => void handleSetDefaultTerminal(item)}
                          />
                        )}
                      </ActionPanel.Section>

                      <ActionPanel.Section title="Copy & Quicklinks">
                        <Action.CopyToClipboard
                          title="Copy Raycast Quicklink URL"
                          content={buildLaunchUrl(item.id)}
                          shortcut={{ modifiers: ["opt"], key: "return" }}
                        />
                        {target.path && (
                          <Action.CopyToClipboard
                            title="Copy Target Path"
                            content={target.path}
                            shortcut={Keyboard.Shortcut.Common.Copy}
                          />
                        )}
                      </ActionPanel.Section>

                      <ActionPanel.Section title="OpenHere">
                        <Action
                          title="Rescan Installed Tools"
                          icon={Icon.ArrowClockwise}
                          shortcut={Keyboard.Shortcut.Common.Refresh}
                          onAction={() => void rescan()}
                        />
                        <Action
                          title="Open OpenHere Settings"
                          icon={Icon.Gear}
                          shortcut={{ modifiers: ["cmd", "shift"], key: "," }}
                          onAction={() => void open("openhere://settings")}
                        />
                      </ActionPanel.Section>
                    </ActionPanel>
                  }
                />
              );
            })}
          </List.Section>
        ))
      )}
    </List>
  );
}
