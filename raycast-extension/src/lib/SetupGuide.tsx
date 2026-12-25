import { Action, ActionPanel, Icon, List } from "@raycast/api";

interface SetupGuideProps {
  reason: "not-installed" | "upgrade-needed" | "error";
  errorMessage?: string;
  onRetry: () => void;
}

export function SetupGuide({ reason, errorMessage, onRetry }: SetupGuideProps) {
  const isUpgrade = reason === "upgrade-needed";
  const isError = reason === "error";

  const title = isUpgrade
    ? "Upgrade OpenHere Required"
    : isError
      ? "Could Not Load OpenHere"
      : "OpenHere Not Installed";

  const description = isUpgrade
    ? "The Raycast extension requires OpenHere v0.2.6+ (for JSON CLI output).\nRun: brew update && brew upgrade openhere && openhere enable"
    : isError
      ? errorMessage ?? "An unexpected error occurred while running the openhere CLI."
      : "Install OpenHere via Homebrew first:\nbrew install frankyhwang/tap/openhere && openhere enable";

  const commandToCopy = isUpgrade
    ? "brew update && brew upgrade openhere && openhere enable"
    : "brew install frankyhwang/tap/openhere && openhere enable";

  return (
    <List.EmptyView
      icon={isError ? Icon.ExclamationMark : Icon.Terminal}
      title={title}
      description={description}
      actions={
        <ActionPanel>
          <Action.CopyToClipboard
            title={isUpgrade ? "Copy Upgrade Command" : "Copy Install Command"}
            content={commandToCopy}
          />
          <Action title="Retry" icon={Icon.ArrowClockwise} onAction={onRetry} />
          <Action.OpenInBrowser title="Open OpenHere on GitHub" url="https://github.com/frankyhwang/OpenHere" />
        </ActionPanel>
      }
    />
  );
}
