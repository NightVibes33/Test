import Foundation
import Combine
import SwiftUI
import UniformTypeIdentifiers
import ZenCore

@MainActor
final class ProfileManager: ObservableObject {
    @Published var profile = LocalProfile()
    @Published private(set) var lastSaved = "Not saved"
    private let url: URL
    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        url = base.appendingPathComponent("ZenMobile/profile.json")
        if let data = try? Data(contentsOf: url), let value = try? JSONDecoder().decode(LocalProfile.self, from: data).validated() { profile = value; lastSaved = "Local profile loaded" }
    }
    func save() throws {
        let value = try profile.validated()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(value).write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
        lastSaved = "Saved locally"
    }
    func importProfile(_ data: Data) throws {
        guard data.count <= 1_200_000 else { throw TransportError.invalidRequest }
        let incoming = try JSONDecoder().decode(LocalProfile.self, from: data).validated()
        let previous = profile
        profile = incoming
        do { try save() } catch { profile = previous; throw error }
    }
    func exportProfile() throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(profile.validated())
    }
}
struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data, .plainText, .json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
enum LocalFileAccess {
    static func read(_ url: URL, limit: Int) throws -> Data {
        let allowed = url.startAccessingSecurityScopedResource()
        defer { if allowed { url.stopAccessingSecurityScopedResource() } }
        let values = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard values.isRegularFile == true, let size = values.fileSize, size <= limit else { throw TransportError.invalidRequest }
        let data = try Data(contentsOf: url)
        guard data.count <= limit else { throw TransportError.invalidRequest }; return data
    }
}
