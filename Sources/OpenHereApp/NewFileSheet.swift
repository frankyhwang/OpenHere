import AppKit
import OpenHereCore
import SwiftUI

final class NewFileSheetModel: ObservableObject {
    @Published var filename: String
    @Published var selectedTemplateID: String
    @Published var errorMessage: String?

    init(templates: [NewFileTemplate]) {
        self.filename = templates.first?.defaultFilename ?? "untitled.txt"
        self.selectedTemplateID = templates.first?.id ?? "txt"
    }
}

struct NewFileSheetView: View {
    let directory: String
    let templates: [NewFileTemplate]
    let language: AppLanguage
    let onClose: () -> Void

    @StateObject private var model: NewFileSheetModel

    init(
        directory: String,
        templates: [NewFileTemplate],
        language: AppLanguage,
        onClose: @escaping () -> Void
    ) {
        self.directory = directory
        self.templates = templates
        self.language = language
        self.onClose = onClose
        _model = StateObject(wrappedValue: NewFileSheetModel(templates: templates))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "doc.badge.plus")
                    .font(.title2)
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.newFileWindowTitle(language))
                        .font(.headline)
                    Text(directory)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            if !templates.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(templates) { tpl in
                            Button(tpl.name) {
                                model.selectedTemplateID = tpl.id
                                model.filename = tpl.defaultFilename
                                model.errorMessage = nil
                            }
                            .buttonStyle(.bordered)
                            .tint(model.selectedTemplateID == tpl.id ? .accentColor : .secondary)
                        }
                    }
                }
            }

            TextField(L10n.placeholderNewFilename(language), text: $model.filename)
                .textFieldStyle(.roundedBorder)
                .onSubmit { createFile() }

            if let errorMessage = model.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button(L10n.buttonCancel(language)) { onClose() }
                    .keyboardShortcut(.cancelAction)
                Button(L10n.buttonCreate(language)) { createFile() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(width: 420)
    }

    private func createFile() {
        let trimmed = model.filename.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            model.errorMessage = L10n.errorEmptyFilename(language)
            return
        }
        guard !trimmed.contains("/") && trimmed != "." && trimmed != ".." else {
            model.errorMessage = L10n.errorInvalidFilename(language)
            return
        }

        let targetURL = URL(fileURLWithPath: directory).appendingPathComponent(trimmed)
        if FileManager.default.fileExists(atPath: targetURL.path) {
            model.errorMessage = L10n.errorFileExists(trimmed, language: language)
            return
        }

        let templateContent = templates.first(where: { $0.id == model.selectedTemplateID && $0.defaultFilename == trimmed })?.content
            ?? templates.first(where: { $0.id == model.selectedTemplateID })?.content
            ?? ""

        do {
            try templateContent.write(to: targetURL, atomically: true, encoding: .utf8)
            if trimmed.hasSuffix(".sh") {
                try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: targetURL.path)
            }
            NSWorkspace.shared.activateFileViewerSelecting([targetURL])
            onClose()
        } catch {
            model.errorMessage = error.localizedDescription
        }
    }
}
