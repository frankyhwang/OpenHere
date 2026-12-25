import AppKit
import OpenHereCore
import SwiftUI

struct NewFileSheetView: View {
    let directory: String
    let templates: [NewFileTemplate]
    let onClose: () -> Void

    @State private var filename: String = "untitled.txt"
    @State private var selectedTemplateID: String = "txt"
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "doc.badge.plus")
                    .font(.title2)
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text("New File")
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
                                selectedTemplateID = tpl.id
                                filename = tpl.defaultFilename
                                errorMessage = nil
                            }
                            .buttonStyle(.bordered)
                            .tint(selectedTemplateID == tpl.id ? .accentColor : .secondary)
                        }
                    }
                }
            }

            TextField("File name (e.g. notes.md, main.py, .env)", text: $filename)
                .textFieldStyle(.roundedBorder)
                .onSubmit { createFile() }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("Cancel") { onClose() }
                    .keyboardShortcut(.cancelAction)
                Button("Create") { createFile() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(width: 420)
        .onAppear {
            if let first = templates.first {
                selectedTemplateID = first.id
                filename = first.defaultFilename
            }
        }
    }

    private func createFile() {
        let trimmed = filename.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Please enter a file name."
            return
        }
        guard !trimmed.contains("/") && trimmed != "." && trimmed != ".." else {
            errorMessage = "File name cannot contain slashes or be '.' / '..'."
            return
        }

        let targetURL = URL(fileURLWithPath: directory).appendingPathComponent(trimmed)
        if FileManager.default.fileExists(atPath: targetURL.path) {
            errorMessage = "A file named \"\(trimmed)\" already exists."
            return
        }

        let templateContent = templates.first(where: { $0.id == selectedTemplateID && $0.defaultFilename == trimmed })?.content
            ?? templates.first(where: { $0.id == selectedTemplateID })?.content
            ?? ""

        do {
            try templateContent.write(to: targetURL, atomically: true, encoding: .utf8)
            if trimmed.hasSuffix(".sh") {
                try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: targetURL.path)
            }
            NSWorkspace.shared.activateFileViewerSelecting([targetURL])
            onClose()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
