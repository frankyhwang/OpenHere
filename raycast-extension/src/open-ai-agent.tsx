import {
  Action,
  ActionPanel,
  Alert,
  Color,
  confirmAlert,
  Form,
  Icon,
  Keyboard,
  List,
  open,
  showToast,
  Toast,
  useNavigation,
} from "@raycast/api";
import { useMemo, useState } from "react";
import { iconForLauncher } from "./lib/icons";
import {
  buildLaunchUrl,
  getExtensionPreferences,
  getLauncherKeywords,
  launchWithOpenHere,
  OpenHereLauncher,
  runOpenHereCli,
  shortenHome,
} from "./lib/openhere";
import { SetupGuide } from "./lib/SetupGuide";
import { useOpenHereData } from "./lib/useOpenHereData";

function AddAgentForm({ onAdded }: { onAdded: () => Promise<void> }) {
  const { pop } = useNavigation();
  const [name, setName] = useState("");
  const [command, setCommand] = useState("");
  const [isSubmitting, setIsSubmitting] = useState(false);

  async function handleSubmit() {
    const trimmedName = name.trim();
    const trimmedCmd = command.trim();
    if (!trimmedName || !trimmedCmd) {
      await showToast({ style: Toast.Style.Failure, title: "Name and command are required" });
      return;
    }
    setIsSubmitting(true);
    const toast = await showToast({ style: Toast.Style.Animated, title: `Adding ${trimmedName}…` });
    try {
      await runOpenHereCli(["agent", "add", trimmedName, trimmedCmd]);
      await onAdded();
      toast.style = Toast.Style.Success;
      toast.title = `Added AI Agent "${trimmedName}"`;
      pop();
    } catch (err) {
      toast.style = Toast.Style.Failure;
      toast.title = "Failed to add AI Agent";
      toast.message = err instanceof Error ? err.message : String(err);
    } finally {
      setIsSubmitting(false);
    }
  }

  return (
    <Form
      isLoading={isSubmitting}
      navigationTitle="Add Custom CLI AI Agent"
      actions={
        <ActionPanel>
          <Action.SubmitForm title="Add AI Agent" icon={Icon.Plus} onSubmit={() => void handleSubmit()} />
        </ActionPanel>
      }
    >
      <Form.TextField
        id="name"
        title="Display Name"
        placeholder="e.g. Claude Fast or My Agent"
        value={name}
        onChange={setName}
      />
      <Form.TextField
        id="command"
        title="CLI Command"
        placeholder="e.g. grok --model grok-4 or my-agent"
        info="Supports bare binary names or commands with extra flags."
        value={command}
        onChange={setCommand}
      />
    </Form>
  );
}

export default function OpenAIAgentCommand() {
  const { state, target, isLoading, errorKind, errorMessage, reload, rescan } = useOpenHereData();
  const { showDisabledLaunchers } = getExtensionPreferences();

  const agents = useMemo(() => {
    if (!state) return [];
    return state.launchers
      .filter((item) => item.category === "agent" && (showDisabledLaunchers || item.enabled))
      .sort((a, b) => {
        if (a.enabled !== b.enabled) return a.enabled ? -1 : 1;
        return 0;
      });
  }, [state, showDisabledLaunchers]);

  const defaultTerminal = useMemo(() => {
    if (!state) return undefined;
    return state.launchers.find((l) => l.isDefault);
  }, [state]);

  const targetDisplay = target.path ? shortenHome(target.path) : "Active Finder Folder";

  async function handleRemoveAgent(item: OpenHereLauncher) {
    const confirmed = await confirmAlert({
      title: `Remove "${item.name}"?`,
      message: "This removes the custom AI agent from OpenHere.",
      primaryAction: { title: "Remove", style: Alert.ActionStyle.Destructive },
    });
    if (!confirmed) return;

    const toast = await showToast({ style: Toast.Style.Animated, title: `Removing ${item.name}…` });
    try {
      await runOpenHereCli(["agent", "remove", item.id]);
      await reload();
      toast.style = Toast.Style.Success;
      toast.title = `Removed ${item.name}`;
    } catch (err) {
      toast.style = Toast.Style.Failure;
      toast.title = "Failed to remove agent";
      toast.message = err instanceof Error ? err.message : String(err);
    }
  }

  const hostHint = defaultTerminal
    ? defaultTerminal.id === "rex" && state
      ? `Launching in Rex (${state.rexLaunchMode})`
      : `Launching in ${defaultTerminal.name}`
    : undefined;

  return (
    <List isLoading={isLoading} searchBarPlaceholder={`Launch AI Agent in ${targetDisplay}…`}>
      {errorKind ? (
        <SetupGuide reason={errorKind} errorMessage={errorMessage} onRetry={() => void reload()} />
      ) : agents.length === 0 && !isLoading ? (
        <List.EmptyView
          icon={Icon.Stars}
          title="No CLI AI Agents Detected"
          description="Install a CLI agent (claude, codex, grok, gemini…) or add a custom one."
          actions={
            <ActionPanel>
              <Action.Push
                title="Add Custom AI Agent"
                icon={Icon.Plus}
                target={<AddAgentForm onAdded={() => reload()} />}
              />
              <Action title="Rescan Installed Tools" icon={Icon.ArrowClockwise} onAction={() => void rescan()} />
            </ActionPanel>
          }
        />
      ) : (
        <List.Section title={`CLI AI Agents — ${targetDisplay}`} subtitle={hostHint}>
          {agents.map((item) => {
            const accessories: List.Item.Accessory[] = [];
            if (!item.isBuiltin) {
              accessories.push({ tag: { value: "Custom", color: Color.Purple } });
            }
            if (!item.enabled) {
              accessories.push({ tag: { value: "Disabled", color: Color.SecondaryText } });
            }
            if (item.cliPath) {
              accessories.push({ tooltip: item.cliPath, text: item.cliBinary ?? item.id });
            }

            return (
              <List.Item
                key={item.id}
                icon={iconForLauncher(item)}
                title={item.name}
                subtitle={item.commandTemplate}
                keywords={getLauncherKeywords(item)}
                accessories={accessories}
                actions={
                  <ActionPanel>
                    <ActionPanel.Section title="Launch">
                      <Action
                        title={`Launch ${item.name} Here`}
                        icon={Icon.Stars}
                        onAction={() => void launchWithOpenHere(item.id, item.name, target.path)}
                      />
                      <Action.CopyToClipboard
                        title="Copy Raycast Quicklink URL"
                        content={buildLaunchUrl(item.id)}
                        shortcut={{ modifiers: ["opt"], key: "return" }}
                      />
                    </ActionPanel.Section>

                    <ActionPanel.Section title="Manage AI Agents">
                      <Action.Push
                        title="Add Custom AI Agent"
                        icon={Icon.Plus}
                        shortcut={Keyboard.Shortcut.Common.New}
                        target={<AddAgentForm onAdded={() => reload()} />}
                      />
                      {!item.isBuiltin && (
                        <Action
                          title="Remove Custom AI Agent"
                          icon={Icon.Trash}
                          style={Action.Style.Destructive}
                          shortcut={Keyboard.Shortcut.Common.Remove}
                          onAction={() => void handleRemoveAgent(item)}
                        />
                      )}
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
      )}
    </List>
  );
}
