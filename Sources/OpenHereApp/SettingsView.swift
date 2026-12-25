import AppKit
import OpenHereCore
import SwiftUI

final class SettingsViewModel: ObservableObject {
    @Published var config: OpenHereConfig
    @Published var detected: [DetectedLauncher]
    @Published var extensionEnabled: Bool = false
    @Published var statusNote: String?

    init() {
        let cfg = ConfigStore.shared.loadConfig()
        self.config = cfg
        self.detected = ConfigStore.shared.refreshDetectedLaunchers(config: cfg)
        refreshExtensionStatus()
    }

    func save() {
        ConfigStore.shared.saveConfig(config)
        detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)
        NotificationCenter.default.post(name: .openHereConfigDidChange, object: nil)
    }

    func refresh() {
        config = ConfigStore.shared.loadConfig()
        detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)
        refreshExtensionStatus()
    }

    func toggleLauncher(_ id: String, enabled: Bool) {
        if enabled {
            config.disabledLauncherIDs.removeAll { $0 == id }
        } else if !config.disabledLauncherIDs.contains(id) {
            config.disabledLauncherIDs.append(id)
        }
        save()
    }

    func addCustomLauncher(
        name: String,
        category: LauncherCategory = .custom,
        appPath: String? = nil,
        cliBinary: String? = nil,
        commandTemplate: String? = nil
    ) {
        let slug = name.lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        let prefix = category == .agent ? "agent" : "custom"
        let id = "\(prefix)-\(slug.isEmpty ? UUID().uuidString.prefix(6).lowercased() : slug)-\(Int(Date().timeIntervalSince1970) % 10000)"
        let symbol: String
        switch category {
        case .terminal: symbol = "terminal"
        case .editor: symbol = "chevron.left.forwardslash.chevron.right"
        case .agent: symbol = "sparkles"
        case .custom: symbol = "bolt.fill"
        }
        let launcher = Launcher(
            id: id,
            name: name,
            category: category,
            appPath: appPath?.isEmpty == true ? nil : appPath,
            cliBinary: cliBinary?.isEmpty == true ? nil : cliBinary,
            commandTemplate: commandTemplate?.isEmpty == true ? nil : commandTemplate,
            iconSymbol: symbol,
            isBuiltin: false
        )
        config.customLaunchers.append(launcher)
        save()
    }

    func addCustomAgent(name: String, command: String) {
        let trimmed = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let hasArgs = trimmed.rangeOfCharacter(from: .whitespaces) != nil
        let firstToken = trimmed.split(whereSeparator: { $0.isWhitespace }).first.map(String.init)
        addCustomLauncher(
            name: name,
            category: .agent,
            cliBinary: firstToken,
            commandTemplate: hasArgs ? trimmed : nil
        )
    }

    func removeCustomLauncher(id: String) {
        config.customLaunchers.removeAll { $0.id == id }
        config.disabledLauncherIDs.removeAll { $0 == id }
        save()
    }

    func refreshExtensionStatus() {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        proc.arguments = ["-m", "-i", OpenHereConstants.extensionBundleID]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
            let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            extensionEnabled = output.contains("+") && output.contains(OpenHereConstants.extensionBundleID)
        } catch {
            extensionEnabled = false
        }
    }

    func enableExtensionNow() {
        let extPath = Bundle.main.bundleURL
            .appendingPathComponent("Contents/PlugIns/OpenHereExtension.appex").path
        let p1 = Process()
        p1.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        p1.arguments = ["-a", extPath]
        try? p1.run()
        p1.waitUntilExit()

        let p2 = Process()
        p2.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        p2.arguments = ["-e", "use", "-i", OpenHereConstants.extensionBundleID]
        try? p2.run()
        p2.waitUntilExit()

        refreshExtensionStatus()
        statusNote = extensionEnabled
            ? "Finder Extension enabled! Right-click in Finder or add OpenHere via View → Customize Toolbar."
            : "Please enable OpenHere in System Settings → General → Login Items & Extensions → Finder Extensions."
    }

    func openSystemExtensionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences") {
            NSWorkspace.shared.open(url)
        }
    }

    var terminals: [DetectedLauncher] {
        detected.filter { $0.launcher.category == .terminal }
    }

    var editors: [DetectedLauncher] {
        detected.filter { $0.launcher.category == .editor }
    }

    var agents: [DetectedLauncher] {
        detected.filter { $0.launcher.category == .agent }
    }
}

struct SettingsView: View {
    @ObservedObject var vm: SettingsViewModel
    @State private var newAgentName = ""
    @State private var newAgentCommand = ""
    @State private var newCustomName = ""
    @State private var newCustomCategory: LauncherCategory = .custom
    @State private var newCustomAppPath = ""
    @State private var newCustomCommand = ""
    @State private var newTemplateName = ""
    @State private var newTemplateFile = ""

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label("General", systemImage: "gearshape") }
            launchersTab
                .tabItem { Label("Apps & Agents", systemImage: "terminal") }
            customTab
                .tabItem { Label("Custom", systemImage: "bolt") }
            menuTab
                .tabItem { Label("Menu & Files", systemImage: "filemenu.and.selection") }
        }
        .padding(16)
        .frame(width: 580, height: 470)
    }

    private var generalTab: some View {
        Form {
            Section("Finder Extension") {
                HStack {
                    Image(systemName: vm.extensionEnabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(vm.extensionEnabled ? .green : .orange)
                    Text(vm.extensionEnabled ? "Finder Extension is active" : "Finder Extension is not enabled")
                    Spacer()
                    Button(vm.extensionEnabled ? "Re-register" : "Enable Now") {
                        vm.enableExtensionNow()
                    }
                    Button("System Settings") {
                        vm.openSystemExtensionSettings()
                    }
                }
                if let note = vm.statusNote {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Terminal Defaults") {
                Picker("Default Terminal", selection: Binding(
                    get: { vm.config.defaultTerminalID ?? "__auto__" },
                    set: {
                        vm.config.defaultTerminalID = ($0 == "__auto__") ? nil : $0
                        vm.save()
                    }
                )) {
                    Text("Automatic (First Installed)").tag("__auto__")
                    ForEach(vm.terminals) { item in
                        Text(item.launcher.name).tag(item.id)
                    }
                }

                Picker("Rex Launch Mode", selection: Binding(
                    get: { vm.config.rexLaunchMode },
                    set: {
                        vm.config.rexLaunchMode = $0
                        vm.save()
                    }
                )) {
                    ForEach(RexLaunchMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }

                Picker("Toolbar Button Click", selection: Binding(
                    get: { vm.config.toolbarClickMode },
                    set: {
                        vm.config.toolbarClickMode = $0
                        vm.save()
                    }
                )) {
                    ForEach(ToolbarClickMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }

                Picker("AI Agent Host Terminal", selection: Binding(
                    get: { vm.config.agentHostTerminalID ?? "__default__" },
                    set: {
                        vm.config.agentHostTerminalID = ($0 == "__default__") ? nil : $0
                        vm.save()
                    }
                )) {
                    Text("Same as Default Terminal").tag("__default__")
                    ForEach(vm.terminals) { item in
                        Text(item.launcher.name).tag(item.id)
                    }
                }
            }

            Section("System Integration") {
                Toggle("Show OpenHere in Menu Bar (works in iCloud & cloud drives)", isOn: Binding(
                    get: { vm.config.showInMenuBar },
                    set: {
                        vm.config.showInMenuBar = $0
                        vm.save()
                    }
                ))
                Toggle("Global Hotkey ⌥⌘T (open active Finder folder in default terminal)", isOn: Binding(
                    get: { vm.config.enableGlobalHotkey },
                    set: {
                        vm.config.enableGlobalHotkey = $0
                        vm.save()
                    }
                ))
            }

            Section {
                HStack {
                    Text("OpenHere v\(OpenHereConstants.version)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Rescan Installed Apps") {
                        vm.refresh()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var launchersTab: some View {
        List {
            Section("Terminals (\(vm.terminals.count) detected)") {
                ForEach(vm.terminals) { item in
                    launcherRow(item)
                }
            }
            Section("Editors & IDEs (\(vm.editors.count) detected)") {
                ForEach(vm.editors) { item in
                    launcherRow(item)
                }
            }
            Section("CLI AI Agents (\(vm.agents.count) detected)") {
                ForEach(vm.agents) { item in
                    launcherRow(item)
                }
                HStack(spacing: 8) {
                    TextField("Name (e.g. Grok CLI)", text: $newAgentName)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 140)
                    TextField("CLI or command (e.g. grok, aider --model ...)", text: $newAgentCommand)
                        .textFieldStyle(.roundedBorder)
                    Button("Add Agent") {
                        let name = newAgentName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cmd = newAgentCommand.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty, !cmd.isEmpty else { return }
                        vm.addCustomAgent(name: name, command: cmd)
                        newAgentName = ""
                        newAgentCommand = ""
                    }
                    .disabled(newAgentName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              newAgentCommand.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(.vertical, 2)
            }
        }
    }

    @ViewBuilder
    private func launcherRow(_ item: DetectedLauncher) -> some View {
        HStack(spacing: 10) {
            Toggle("", isOn: Binding(
                get: { vm.config.isLauncherEnabled(item.id) },
                set: { vm.toggleLauncher(item.id, enabled: $0) }
            ))
            .labelsHidden()

            if let img = LauncherIconResolver.icon(for: item, in: .main, size: 20) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 20, height: 20)
            } else {
                Image(systemName: item.launcher.iconSymbol ?? "terminal")
                    .frame(width: 20, height: 20)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.launcher.name)
                        .font(.body)
                    if !item.launcher.isBuiltin {
                        Text("Custom")
                            .font(.caption2)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.accentColor.opacity(0.15))
                            .cornerRadius(4)
                    }
                }
                Text(item.launcher.commandTemplate ?? item.resolvedAppPath ?? item.resolvedCLIPath ?? item.launcher.cliBinary ?? "")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            if !item.launcher.isBuiltin {
                Button(role: .destructive) {
                    vm.removeCustomLauncher(id: item.id)
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
            }
        }
    }

    private var customTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            GroupBox("Add Custom Launcher") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        TextField("Display Name (e.g. Lazygit in Rex, Fork, My Agent)", text: $newCustomName)
                        Picker("Category", selection: $newCustomCategory) {
                            Text("Custom Action").tag(LauncherCategory.custom)
                            Text("AI Agent").tag(LauncherCategory.agent)
                            Text("Terminal").tag(LauncherCategory.terminal)
                            Text("Editor").tag(LauncherCategory.editor)
                        }
                        .labelsHidden()
                        .frame(width: 130)
                    }
                    if newCustomCategory != .agent {
                        HStack {
                            TextField("App Path (optional, e.g. /Applications/Fork.app)", text: $newCustomAppPath)
                            Button("Browse…") {
                                let panel = NSOpenPanel()
                                panel.allowedContentTypes = [.applicationBundle]
                                panel.directoryURL = URL(fileURLWithPath: "/Applications")
                                if panel.runModal() == .OK, let url = panel.url {
                                    newCustomAppPath = url.path
                                    if newCustomName.isEmpty {
                                        newCustomName = url.deletingPathExtension().lastPathComponent
                                    }
                                }
                            }
                        }
                    }
                    TextField(
                        newCustomCategory == .agent
                            ? "CLI or Command (e.g. grok, my-agent --model fast)"
                            : "Or Shell Command (variables: {path}, {dir}, {name})",
                        text: $newCustomCommand
                    )
                    HStack {
                        Text(newCustomCategory == .agent
                             ? "Runs interactively inside your selected AI Agent Host Terminal."
                             : "Variables are automatically POSIX-escaped for safety.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Add") {
                            let name = newCustomName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !name.isEmpty else { return }
                            if newCustomCategory == .agent {
                                vm.addCustomAgent(name: name, command: newCustomCommand)
                            } else {
                                vm.addCustomLauncher(
                                    name: name,
                                    category: newCustomCategory,
                                    appPath: newCustomAppPath.trimmingCharacters(in: .whitespacesAndNewlines),
                                    commandTemplate: newCustomCommand.trimmingCharacters(in: .whitespacesAndNewlines)
                                )
                            }
                            newCustomName = ""
                            newCustomAppPath = ""
                            newCustomCommand = ""
                        }
                        .disabled(newCustomName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                                  (newCustomAppPath.isEmpty && newCustomCommand.isEmpty))
                    }
                }
                .padding(6)
            }

            List {
                if vm.config.customLaunchers.isEmpty {
                    Text("No custom launchers yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(vm.config.customLaunchers) { launcher in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(launcher.name).font(.headline)
                                    Text(launcher.category.rawValue)
                                        .font(.caption2)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(Color.secondary.opacity(0.15))
                                        .cornerRadius(4)
                                }
                                Text(launcher.commandTemplate ?? launcher.cliBinary ?? launcher.appPath ?? "")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                vm.removeCustomLauncher(id: launcher.id)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            }
        }
    }

    private var menuTab: some View {
        Form {
            Section("Finder Menu Items") {
                Toggle("Collapse all items under single 'OpenHere' submenu", isOn: binding(\.collapseIntoSubmenu))
                Toggle("Show 1-Click Default Terminal item", isOn: binding(\.showQuickDefaultTerminal))
                Toggle("Show 'Open Terminal' submenu (all installed terminals)", isOn: binding(\.showTerminalsSubmenu))
                Toggle("Show 'Open With Editor' submenu", isOn: binding(\.showEditorsSubmenu))
                Toggle("Show 'Open AI Agent' submenu", isOn: binding(\.showAgentsSubmenu))
                Toggle("Show 'New File…'", isOn: binding(\.showNewFile))
                Toggle("Show 'Copy Path'", isOn: binding(\.showCopyPath))
                Toggle("Show 'Copy Name'", isOn: binding(\.showCopyName))
                Toggle("Show 'Go to Parent Folder'", isOn: binding(\.showGoToParent))
                Toggle("Show App & Action Icons", isOn: binding(\.showMenuIcons))
            }

            Section("New File Templates") {
                HStack {
                    TextField("Label (e.g. Swift)", text: $newTemplateName)
                    TextField("Filename (e.g. main.swift)", text: $newTemplateFile)
                    Button("Add") {
                        let name = newTemplateName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let file = newTemplateFile.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty, !file.isEmpty else { return }
                        vm.config.newFileTemplates.append(NewFileTemplate(name: name, defaultFilename: file))
                        vm.save()
                        newTemplateName = ""
                        newTemplateFile = ""
                    }
                }
                ForEach(vm.config.newFileTemplates) { tpl in
                    HStack {
                        Text(tpl.name)
                        Spacer()
                        Text(tpl.defaultFilename)
                            .foregroundStyle(.secondary)
                        Button(role: .destructive) {
                            vm.config.newFileTemplates.removeAll { $0.id == tpl.id }
                            vm.save()
                        } label: {
                            Image(systemName: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func binding(_ keyPath: WritableKeyPath<MenuOptions, Bool>) -> Binding<Bool> {
        Binding(
            get: { vm.config.menu[keyPath: keyPath] },
            set: {
                vm.config.menu[keyPath: keyPath] = $0
                vm.save()
            }
        )
    }
}

extension Notification.Name {
    static let openHereConfigDidChange = Notification.Name("dev.openhere.configDidChange")
}
