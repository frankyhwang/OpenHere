import { Action, ActionPanel, Color, Icon, List, open, showToast, Toast } from "@raycast/api";
import { iconForLauncher } from "./lib/icons";
import { runOpenHereCli } from "./lib/openhere";
import { SetupGuide } from "./lib/SetupGuide";
import { useOpenHereData } from "./lib/useOpenHereData";

const REX_MODES = [
  { id: "app_native", title: "Rex App (Native)", subtitle: "Open folder directly in Rex.app" },
  { id: "new_session", title: "New Session", subtitle: "rex new --cwd <dir>" },
  { id: "new_window", title: "New Tab / Window", subtitle: "rex window new --cwd <dir>" },
] as const;

const TOOLBAR_MODES = [
  { id: "direct", title: "Direct Default Terminal", subtitle: "Click opens default terminal; ⌥+Click opens menu" },
  { id: "menu", title: "Dropdown Menu", subtitle: "Click always opens the full menu" },
] as const;

const LANGUAGES = [
  { id: "system", title: "Follow System", subtitle: "Match macOS preferred language" },
  { id: "en", title: "English", subtitle: "Force English UI" },
  { id: "zh-Hans", title: "简体中文", subtitle: "Force Simplified Chinese UI" },
] as const;

export default function ConfigureOpenHereCommand() {
  const { state, isLoading, errorKind, errorMessage, reload, rescan } = useOpenHereData();

  async function applyCliSetting(args: string[], successTitle: string) {
    const toast = await showToast({ style: Toast.Style.Animated, title: "Updating OpenHere…" });
    try {
      await runOpenHereCli(args);
      await reload();
      toast.style = Toast.Style.Success;
      toast.title = successTitle;
    } catch (err) {
      toast.style = Toast.Style.Failure;
      toast.title = "Failed to update setting";
      toast.message = err instanceof Error ? err.message : String(err);
    }
  }

  const terminals = state?.launchers.filter((l) => l.category === "terminal") ?? [];
  const hasRex = terminals.some((t) => t.id === "rex");

  return (
    <List isLoading={isLoading} searchBarPlaceholder="Search OpenHere settings…">
      {errorKind ? (
        <SetupGuide reason={errorKind} errorMessage={errorMessage} onRetry={() => void reload()} />
      ) : state ? (
        <>
          <List.Section title="Default Terminal">
            {terminals.map((term) => (
              <List.Item
                key={term.id}
                icon={iconForLauncher(term)}
                title={term.name}
                accessories={
                  term.isDefault
                    ? [{ icon: { source: Icon.CheckCircle, tintColor: Color.Green }, text: "Active" }]
                    : []
                }
                actions={
                  <ActionPanel>
                    <Action
                      title={`Set Default Terminal to ${term.name}`}
                      icon={Icon.Star}
                      onAction={() => void applyCliSetting(["default", term.id], `Default terminal: ${term.name}`)}
                    />
                  </ActionPanel>
                }
              />
            ))}
          </List.Section>

          {hasRex && (
            <List.Section title="Rex Launch Mode">
              {REX_MODES.map((mode) => {
                const active = state.rexLaunchMode === mode.id;
                return (
                  <List.Item
                    key={mode.id}
                    icon={active ? { source: Icon.CheckCircle, tintColor: Color.Green } : Icon.Circle}
                    title={mode.title}
                    subtitle={mode.subtitle}
                    actions={
                      <ActionPanel>
                        <Action
                          title={`Use ${mode.title}`}
                          icon={Icon.Terminal}
                          onAction={() => void applyCliSetting(["rex-mode", mode.id], `Rex mode: ${mode.title}`)}
                        />
                      </ActionPanel>
                    }
                  />
                );
              })}
            </List.Section>
          )}

          <List.Section title="Finder Toolbar Click Behavior">
            {TOOLBAR_MODES.map((mode) => {
              const active = state.toolbarClickMode === mode.id;
              return (
                <List.Item
                  key={mode.id}
                  icon={active ? { source: Icon.CheckCircle, tintColor: Color.Green } : Icon.Circle}
                  title={mode.title}
                  subtitle={mode.subtitle}
                  actions={
                    <ActionPanel>
                      <Action
                        title={`Use ${mode.title}`}
                        icon={Icon.AppWindow}
                        onAction={() => void applyCliSetting(["toolbar-mode", mode.id], `Toolbar click: ${mode.title}`)}
                      />
                    </ActionPanel>
                  }
                />
              );
            })}
          </List.Section>

          <List.Section title="Interface Language">
            {LANGUAGES.map((lang) => {
              const active = state.language === lang.id;
              return (
                <List.Item
                  key={lang.id}
                  icon={active ? { source: Icon.CheckCircle, tintColor: Color.Green } : Icon.Globe}
                  title={lang.title}
                  subtitle={lang.subtitle}
                  actions={
                    <ActionPanel>
                      <Action
                        title={`Switch Language to ${lang.title}`}
                        icon={Icon.Globe}
                        onAction={() => void applyCliSetting(["language", lang.id], `Language: ${lang.title}`)}
                      />
                    </ActionPanel>
                  }
                />
              );
            })}
          </List.Section>

          <List.Section title="System & Maintenance" subtitle={`OpenHere v${state.version}`}>
            <List.Item
              icon={state.launchAtLogin ? { source: Icon.CheckCircle, tintColor: Color.Green } : Icon.Power}
              title="Launch at Login"
              subtitle="macOS System Settings → Open at Login"
              accessories={[{ tag: state.launchAtLogin ? { value: "On", color: Color.Green } : "Off" }]}
              actions={
                <ActionPanel>
                  <Action
                    title={state.launchAtLogin ? "Disable Launch at Login" : "Enable Launch at Login"}
                    icon={Icon.Power}
                    onAction={() =>
                      void applyCliSetting(
                        ["autostart", state.launchAtLogin ? "off" : "on"],
                        state.launchAtLogin ? "Launch at Login disabled" : "Launch at Login enabled",
                      )
                    }
                  />
                </ActionPanel>
              }
            />
            <List.Item
              icon={Icon.ArrowClockwise}
              title="Rescan Installed Tools"
              subtitle="Sync config.json & detect newly installed terminals, editors, and AI CLIs"
              actions={
                <ActionPanel>
                  <Action title="Rescan Now" icon={Icon.ArrowClockwise} onAction={() => void rescan()} />
                </ActionPanel>
              }
            />
            <List.Item
              icon={Icon.Gear}
              title="Open Native OpenHere Settings Window"
              subtitle="Manage enabled launchers, custom commands, and menu layout"
              actions={
                <ActionPanel>
                  <Action
                    title="Open Settings Window"
                    icon={Icon.Gear}
                    onAction={() => void open("openhere://settings")}
                  />
                </ActionPanel>
              }
            />
          </List.Section>
        </>
      ) : null}
    </List>
  );
}
