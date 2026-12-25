import AppKit
import OpenHereCore
import SwiftUI

final class SettingsViewModel: ObservableObject {
    @Published var config: OpenHereConfig
    @Published var detected: [DetectedLauncher]
    @Published var extensionEnabled: Bool = false
    @Published var statusNote: String?

    @Published var newAgentName = ""
    @Published var newAgentCommand = ""
    @Published var newCustomName = ""
    @Published var newCustomCategory: LauncherCategory = .custom
    @Published var newCustomAppPath = ""
    @Published var newCustomCommand = ""
    @Published var newTemplateName = ""
    @Published var newTemplateFile = ""

    init() {
        var cfg = ConfigStore.shared.loadConfig()
        Self.syncLaunchAtLoginFromSystem(&cfg)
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
        var cfg = ConfigStore.shared.loadConfig()
        Self.syncLaunchAtLoginFromSystem(&cfg)
        config = cfg
        detected = ConfigStore.shared.refreshDetectedLaunchers(config: config)
        refreshExtensionStatus()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LaunchAgentManager.setEnabled(enabled)
            let live = LaunchAgentManager.currentStatus()
            config.launchAtLogin = live == .unavailable ? enabled : live.isEnabled
        } catch {
            config.launchAtLogin = LaunchAgentManager.isEnabled()
        }
        save()
    }

    private static func syncLaunchAtLoginFromSystem(_ cfg: inout OpenHereConfig) {
        let live = LaunchAgentManager.currentStatus()
        switch live {
        case .enabled:
            cfg.launchAtLogin = true
        case .notRegistered, .requiresApproval:
            cfg.launchAtLogin = false
        case .notFound, .unavailable:
            break
        }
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
            ? L10n.statusExtensionEnabled(config.language)
            : L10n.statusExtensionNeedsManualEnable(config.language)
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

    private var lang: AppLanguage { vm.config.language }

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label(L10n.tabGeneral(lang), systemImage: "gearshape") }
            launchersTab
                .tabItem { Label(L10n.tabAppsAndAgents(lang), systemImage: "terminal") }
            customTab
                .tabItem { Label(L10n.tabCustom(lang), systemImage: "bolt") }
            menuTab
                .tabItem { Label(L10n.tabMenuAndFiles(lang), systemImage: "filemenu.and.selection") }
        }
        .padding(16)
        .frame(width: 600, height: 500)
    }

    private var generalTab: some View {
        Form {
            Section(L10n.sectionFinderExtension(lang)) {
                HStack {
                    Image(systemName: vm.extensionEnabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(vm.extensionEnabled ? .green : .orange)
                    Text(vm.extensionEnabled ? L10n.extensionActive(lang) : L10n.extensionNotEnabled(lang))
                    Spacer()
                    Button(vm.extensionEnabled ? L10n.buttonReregister(lang) : L10n.buttonEnableNow(lang)) {
                        vm.enableExtensionNow()
                    }
                    Button(L10n.buttonSystemSettings(lang)) {
                        vm.openSystemExtensionSettings()
                    }
                }
                if let note = vm.statusNote {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section(L10n.sectionTerminalDefaults(lang)) {
                Picker(L10n.pickerDefaultTerminal(lang), selection: Binding(
                    get: { vm.config.defaultTerminalID ?? "__auto__" },
                    set: {
                        vm.config.defaultTerminalID = ($0 == "__auto__") ? nil : $0
                        vm.save()
                    }
                )) {
                    Text(L10n.automaticFirstInstalled(lang)).tag("__auto__")
                    ForEach(vm.terminals) { item in
                        Text(item.launcher.name).tag(item.id)
                    }
                }

                Picker(L10n.pickerRexLaunchMode(lang), selection: Binding(
                    get: { vm.config.rexLaunchMode },
                    set: {
                        vm.config.rexLaunchMode = $0
                        vm.save()
                    }
                )) {
                    ForEach(RexLaunchMode.allCases, id: \.self) { mode in
                        Text(mode.localizedName(for: lang)).tag(mode)
                    }
                }

                Picker(L10n.pickerToolbarClick(lang), selection: Binding(
                    get: { vm.config.toolbarClickMode },
                    set: {
                        vm.config.toolbarClickMode = $0
                        vm.save()
                    }
                )) {
                    ForEach(ToolbarClickMode.allCases, id: \.self) { mode in
                        Text(mode.localizedName(for: lang)).tag(mode)
                    }
                }

                Picker(L10n.pickerAgentHostTerminal(lang), selection: Binding(
                    get: { vm.config.agentHostTerminalID ?? "__default__" },
                    set: {
                        vm.config.agentHostTerminalID = ($0 == "__default__") ? nil : $0
                        vm.save()
                    }
                )) {
                    Text(L10n.sameAsDefaultTerminal(lang)).tag("__default__")
                    ForEach(vm.terminals) { item in
                        Text(item.launcher.name).tag(item.id)
                    }
                }
            }

            Section(L10n.sectionSystemIntegration(lang)) {
                Picker(L10n.pickerLanguage(lang), selection: Binding(
                    get: { vm.config.language },
                    set: {
                        vm.config.language = $0
                        vm.statusNote = nil
                        vm.save()
                    }
                )) {
                    ForEach(AppLanguage.allCases, id: \.self) { option in
                        Text(option.localizedName(in: lang)).tag(option)
                    }
                }

                Toggle(L10n.toggleLaunchAtLogin(lang), isOn: Binding(
                    get: { vm.config.launchAtLogin },
                    set: { vm.setLaunchAtLogin($0) }
                ))

                Toggle(L10n.toggleShowInMenuBar(lang), isOn: Binding(
                    get: { vm.config.showInMenuBar },
                    set: {
                        vm.config.showInMenuBar = $0
                        vm.save()
                    }
                ))
                Toggle(L10n.toggleGlobalHotkey(lang), isOn: Binding(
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
                    Button(L10n.buttonRescanApps(lang)) {
                        vm.refresh()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var launchersTab: some View {
        List {
            Section(L10n.sectionTerminals(vm.terminals.count, language: lang)) {
                ForEach(vm.terminals) { item in
                    launcherRow(item)
                }
            }
            Section(L10n.sectionEditors(vm.editors.count, language: lang)) {
                ForEach(vm.editors) { item in
                    launcherRow(item)
                }
            }
            Section(L10n.sectionAgents(vm.agents.count, language: lang)) {
                ForEach(vm.agents) { item in
                    launcherRow(item)
                }
                HStack(spacing: 8) {
                    TextField(L10n.placeholderAgentName(lang), text: $vm.newAgentName)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 145)
                    TextField(L10n.placeholderAgentCommand(lang), text: $vm.newAgentCommand)
                        .textFieldStyle(.roundedBorder)
                    Button(L10n.buttonAddAgent(lang)) {
                        let name = vm.newAgentName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cmd = vm.newAgentCommand.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty, !cmd.isEmpty else { return }
                        vm.addCustomAgent(name: name, command: cmd)
                        vm.newAgentName = ""
                        vm.newAgentCommand = ""
                    }
                    .disabled(vm.newAgentName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              vm.newAgentCommand.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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
                        Text(L10n.badgeCustom(lang))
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
            GroupBox(L10n.groupAddCustomLauncher(lang)) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        TextField(L10n.placeholderCustomName(lang), text: $vm.newCustomName)
                        Picker("", selection: $vm.newCustomCategory) {
                            Text(LauncherCategory.custom.localizedName(for: lang)).tag(LauncherCategory.custom)
                            Text(LauncherCategory.agent.localizedName(for: lang)).tag(LauncherCategory.agent)
                            Text(LauncherCategory.terminal.localizedName(for: lang)).tag(LauncherCategory.terminal)
                            Text(LauncherCategory.editor.localizedName(for: lang)).tag(LauncherCategory.editor)
                        }
                        .labelsHidden()
                        .frame(width: 130)
                    }
                    if vm.newCustomCategory != .agent {
                        HStack {
                            TextField(L10n.placeholderCustomAppPath(lang), text: $vm.newCustomAppPath)
                            Button(L10n.buttonBrowse(lang)) {
                                let panel = NSOpenPanel()
                                panel.allowedContentTypes = [.applicationBundle]
                                panel.directoryURL = URL(fileURLWithPath: "/Applications")
                                if panel.runModal() == .OK, let url = panel.url {
                                    vm.newCustomAppPath = url.path
                                    if vm.newCustomName.isEmpty {
                                        vm.newCustomName = url.deletingPathExtension().lastPathComponent
                                    }
                                }
                            }
                        }
                    }
                    TextField(
                        vm.newCustomCategory == .agent
                            ? L10n.placeholderCustomAgentCommand(lang)
                            : L10n.placeholderCustomShellCommand(lang),
                        text: $vm.newCustomCommand
                    )
                    HStack {
                        Text(vm.newCustomCategory == .agent
                             ? L10n.hintCustomAgent(lang)
                             : L10n.hintCustomShell(lang))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(L10n.buttonAdd(lang)) {
                            let name = vm.newCustomName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !name.isEmpty else { return }
                            if vm.newCustomCategory == .agent {
                                vm.addCustomAgent(name: name, command: vm.newCustomCommand)
                            } else {
                                vm.addCustomLauncher(
                                    name: name,
                                    category: vm.newCustomCategory,
                                    appPath: vm.newCustomAppPath.trimmingCharacters(in: .whitespacesAndNewlines),
                                    commandTemplate: vm.newCustomCommand.trimmingCharacters(in: .whitespacesAndNewlines)
                                )
                            }
                            vm.newCustomName = ""
                            vm.newCustomAppPath = ""
                            vm.newCustomCommand = ""
                        }
                        .disabled(vm.newCustomName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                                  (vm.newCustomAppPath.isEmpty && vm.newCustomCommand.isEmpty))
                    }
                }
                .padding(6)
            }

            List {
                if vm.config.customLaunchers.isEmpty {
                    Text(L10n.emptyCustomLaunchers(lang))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(vm.config.customLaunchers) { launcher in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(launcher.name).font(.headline)
                                    Text(launcher.category.localizedName(for: lang))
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
            Section(L10n.sectionFinderMenuItems(lang)) {
                Toggle(L10n.toggleCollapseSubmenu(lang), isOn: binding(\.collapseIntoSubmenu))
                Toggle(L10n.toggleQuickDefaultTerminal(lang), isOn: binding(\.showQuickDefaultTerminal))
                Toggle(L10n.toggleTerminalsSubmenu(lang), isOn: binding(\.showTerminalsSubmenu))
                Toggle(L10n.toggleEditorsSubmenu(lang), isOn: binding(\.showEditorsSubmenu))
                Toggle(L10n.toggleAgentsSubmenu(lang), isOn: binding(\.showAgentsSubmenu))
                Toggle(L10n.toggleShowNewFile(lang), isOn: binding(\.showNewFile))
                Toggle(L10n.toggleShowCopyPath(lang), isOn: binding(\.showCopyPath))
                Toggle(L10n.toggleShowCopyName(lang), isOn: binding(\.showCopyName))
                Toggle(L10n.toggleShowGoToParent(lang), isOn: binding(\.showGoToParent))
                Toggle(L10n.toggleShowMenuIcons(lang), isOn: binding(\.showMenuIcons))
            }

            Section(L10n.sectionNewFileTemplates(lang)) {
                HStack {
                    TextField(L10n.placeholderTemplateLabel(lang), text: $vm.newTemplateName)
                    TextField(L10n.placeholderTemplateFilename(lang), text: $vm.newTemplateFile)
                    Button(L10n.buttonAdd(lang)) {
                        let name = vm.newTemplateName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let file = vm.newTemplateFile.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty, !file.isEmpty else { return }
                        vm.config.newFileTemplates.append(NewFileTemplate(name: name, defaultFilename: file))
                        vm.save()
                        vm.newTemplateName = ""
                        vm.newTemplateFile = ""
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
