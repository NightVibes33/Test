import SwiftUI
import UniformTypeIdentifiers
import ZenCore

struct WorkspaceView: View {
    @ObservedObject var profiles: ProfileManager
    @State private var importing = false
    @State private var exporting = false
    @State private var importKind: Kind = .profile
    @State private var exportKind: Kind = .profile
    @State private var document = ExportDocument()
    @State private var alert: String?
    enum Kind { case profile, script
        var type: UTType { self == .profile ? .json : (UTType(filenameExtension: "gpc") ?? .plainText) }
        var name: String { self == .profile ? "ZenMobile-profile.json" : "local-script.gpc" }
    }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Local planning only", systemImage: "externaldrive").foregroundStyle(.teal)
                    Text("This workspace stays on your iPhone. Slot notes are not device memory; source files are not uploaded, compiled or programmed.")
                        .font(.footnote).foregroundStyle(.secondary)
                    TextField("Profile name", text: $profiles.profile.name)
                    Button { perform { try profiles.save(); alert = "Local profile saved." } } label: { Label("Save local profile", systemImage: "checkmark.circle") }
                    Text(profiles.lastSaved).font(.caption).foregroundStyle(.secondary)
                }
                Section("Eight memory-slot notes") {
                    ForEach(0..<8, id: \.self) { index in
                        HStack { Text(String(format: "%02d", index + 1)).font(.system(.body, design: .monospaced).weight(.semibold)).foregroundStyle(.teal)
                            TextField("Offline note", text: Binding(get: { profiles.profile.slotNotes[index] }, set: { profiles.profile.slotNotes[index] = String($0.prefix(500)) }))
                        }
                    }
                }
                Section("Script workspace") {
                    NavigationLink("Local GPC text editor") { ScriptEditor(profiles: profiles) }
                    Button { importKind = .script; importing = true } label: { Label("Import source text", systemImage: "square.and.arrow.down") }
                    Button { perform { document = ExportDocument(data: Data(profiles.profile.script.utf8)); exportKind = .script; exporting = true } } label: {
                        Label("Export source text", systemImage: "square.and.arrow.up")
                    }
                }
                Section("Profile files") {
                    Button { importKind = .profile; importing = true } label: { Label("Import profile JSON", systemImage: "square.and.arrow.down") }
                    Button { perform { document = ExportDocument(data: try profiles.exportProfile()); exportKind = .profile; exporting = true } } label: {
                        Label("Export profile JSON", systemImage: "square.and.arrow.up")
                    }
                }
            }.navigationTitle("Workspace")
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: importKind == .profile ? [.json] : [.plainText, UTType(filenameExtension: "gpc") ?? .data]) { result in
            perform {
                let data = try LocalFileAccess.read(try result.get(), limit: 1_200_000)
                if importKind == .profile { try profiles.importProfile(data) }
                else {
                    guard data.count <= 1_000_000, let text = String(data: data, encoding: .utf8) else { throw TransportError.invalidRequest }
                    profiles.profile.script = text; try profiles.save()
                }
                alert = "File imported locally."
            }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: exportKind.type, defaultFilename: exportKind.name) { result in
            if case .failure = result { alert = "File export failed." }
        }
        .alert("Workspace", isPresented: Binding(get: { alert != nil }, set: { if !$0 { alert = nil } })) { Button("OK", role: .cancel) { alert = nil } } message: { Text(alert ?? "") }
    }
    private func perform(_ block: () throws -> Void) {
        do { try block() } catch { alert = "Could not complete the local file operation. Check the file format and size." }
    }
}
struct ScriptEditor: View {
    @ObservedObject var profiles: ProfileManager
    @State private var status = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Image(systemName: "doc.text"); Text("Local source text").font(.subheadline.weight(.semibold)); Spacer()
                Text("\(profiles.profile.script.utf8.count) bytes").font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
                .padding(12).background(.thinMaterial)
            TextEditor(text: $profiles.profile.script)
                .font(.system(.subheadline, design: .monospaced))
                .autocorrectionDisabled().textInputAutocapitalization(.never).padding(6)
            Text("Local editing only. No compiler or programming transport is connected.").font(.footnote).foregroundStyle(.secondary).padding(12)
            if !status.isEmpty { Text(status).font(.footnote).padding(.horizontal, 12) }
        }.navigationTitle("Script editor").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Save") { do { try profiles.save(); status = "Saved locally" } catch { status = "Save failed: invalid file size or profile." } } } }
    }
}
