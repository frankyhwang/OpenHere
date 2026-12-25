import { Action, ActionPanel, closeMainWindow, Form, Icon, Keyboard, open, showHUD, showToast, Toast } from "@raycast/api";
import * as fs from "node:fs";
import * as path from "node:path";
import { useMemo, useState } from "react";
import {
  buildLaunchUrl,
  buildNewFileUrl,
  resolveDirectoryForTarget,
  shortenHome,
} from "./lib/openhere";
import { useOpenHereData } from "./lib/useOpenHereData";

interface FileTemplate {
  id: string;
  title: string;
  extension: string;
  content: string;
  executable?: boolean;
}

const TEMPLATES: FileTemplate[] = [
  { id: "empty", title: "Empty File", extension: "", content: "" },
  { id: "markdown", title: "Markdown (.md)", extension: ".md", content: "# Title\n\n" },
  { id: "swift", title: "Swift (.swift)", extension: ".swift", content: "import Foundation\n\n" },
  { id: "typescript", title: "TypeScript (.ts)", extension: ".ts", content: "export {};\n" },
  {
    id: "python",
    title: "Python (.py)",
    extension: ".py",
    content: '#!/usr/bin/env python3\n\ndef main() -> None:\n    pass\n\n\nif __name__ == "__main__":\n    main()\n',
  },
  {
    id: "shell",
    title: "Shell Script (.sh)",
    extension: ".sh",
    content: "#!/usr/bin/env bash\nset -euo pipefail\n\n",
    executable: true,
  },
  { id: "json", title: "JSON (.json)", extension: ".json", content: "{\n  \n}\n" },
];

export default function NewFileCommand() {
  const { state, target, isLoading } = useOpenHereData();
  const [fileName, setFileName] = useState("");
  const [templateID, setTemplateID] = useState("empty");
  const [editorID, setEditorID] = useState("none");
  const [isCreating, setIsCreating] = useState(false);

  const targetDir = useMemo(() => resolveDirectoryForTarget(target.path), [target.path]);

  const editors = useMemo(() => {
    if (!state) return [];
    return state.launchers.filter((l) => l.category === "editor" && l.enabled);
  }, [state]);

  async function handleSubmit() {
    const raw = fileName.trim();
    if (!raw) {
      await showToast({ style: Toast.Style.Failure, title: "Please enter a file name" });
      return;
    }
    if (raw.includes("/") || raw.includes("\0") || raw === "." || raw === "..") {
      await showToast({ style: Toast.Style.Failure, title: "File name cannot contain slashes or invalid paths" });
      return;
    }

    const template = TEMPLATES.find((t) => t.id === templateID) ?? TEMPLATES[0];
    const finalName =
      template.extension && !path.extname(raw) ? `${raw}${template.extension}` : raw;
    const fullPath = path.join(targetDir, finalName);

    if (fs.existsSync(fullPath)) {
      await showToast({
        style: Toast.Style.Failure,
        title: "File already exists",
        message: finalName,
      });
      return;
    }

    setIsCreating(true);
    try {
      fs.writeFileSync(fullPath, template.content, { encoding: "utf8", flag: "wx" });
      if (template.executable) {
        fs.chmodSync(fullPath, 0o755);
      }

      if (editorID !== "none") {
        await open(buildLaunchUrl(editorID, fullPath));
      }
      await closeMainWindow();
      await showHUD(`Created ${finalName}`);
    } catch (err) {
      await showToast({
        style: Toast.Style.Failure,
        title: "Failed to create file",
        message: err instanceof Error ? err.message : String(err),
      });
    } finally {
      setIsCreating(false);
    }
  }

  return (
    <Form
      isLoading={isLoading || isCreating}
      navigationTitle="New File in Finder"
      actions={
        <ActionPanel>
          <Action.SubmitForm title="Create File" icon={Icon.NewDocument} onSubmit={() => void handleSubmit()} />
          <Action
            title="Open Native OpenHere New File Sheet"
            icon={Icon.Window}
            shortcut={Keyboard.Shortcut.Common.Open}
            onAction={async () => {
              await open(buildNewFileUrl(targetDir));
              await closeMainWindow();
            }}
          />
        </ActionPanel>
      }
    >
      <Form.Description title="Target Folder" text={shortenHome(targetDir)} />
      <Form.TextField
        id="fileName"
        title="File Name"
        placeholder="e.g. notes.md or script.sh"
        autoFocus
        value={fileName}
        onChange={setFileName}
      />
      <Form.Dropdown id="template" title="Template" value={templateID} onChange={setTemplateID}>
        {TEMPLATES.map((tpl) => (
          <Form.Dropdown.Item key={tpl.id} value={tpl.id} title={tpl.title} />
        ))}
      </Form.Dropdown>
      <Form.Dropdown
        id="editor"
        title="Open After Creating"
        value={editorID}
        onChange={setEditorID}
        storeValue
      >
        <Form.Dropdown.Item value="none" title="Don't Open" icon={Icon.MinusCircle} />
        {editors.map((ed) => (
          <Form.Dropdown.Item
            key={ed.id}
            value={ed.id}
            title={ed.name}
            icon={ed.appPath ? { fileIcon: ed.appPath } : Icon.Code}
          />
        ))}
      </Form.Dropdown>
    </Form>
  );
}
