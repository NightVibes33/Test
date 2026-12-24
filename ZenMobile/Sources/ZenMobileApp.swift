import SwiftUI
import ZenCore

@main
@MainActor
struct ZenMobileApp: App {
    @StateObject private var discovery: DeviceDiscovery
    @StateObject private var diagnostics: DeviceDiagnostics
    @StateObject private var studio: StudioModel
    @StateObject private var profiles = ProfileManager()
    @AppStorage("theme") private var theme = "system"
    @Environment(\.scenePhase) private var phase

    init() {
        let d = DeviceDiagnostics()
        let device = DeviceDiscovery()
        device.event = { [weak d] event in d?.log(event) }
        _diagnostics = StateObject(wrappedValue: d)
        _discovery = StateObject(wrappedValue: device)
        _studio = StateObject(wrappedValue: StudioModel(diagnostics: d))
    }
    var body: some Scene {
        WindowGroup {
            TabView {
                DashboardView(discovery: discovery, diagnostics: diagnostics).tabItem { Label("Devices", systemImage: "gamecontroller") }
                StudioView(model: studio).tabItem { Label("Studio", systemImage: "globe") }
                WorkspaceView(profiles: profiles).tabItem { Label("Workspace", systemImage: "folder") }
                DiagnosticsView(discovery: discovery, diagnostics: diagnostics).tabItem { Label("Diagnostics", systemImage: "waveform.path.ecg") }
                SettingsView(theme: $theme).tabItem { Label("Settings", systemImage: "gearshape") }
            }
            .tint(.teal)
            .preferredColorScheme(theme == "dark" ? .dark : theme == "light" ? .light : nil)
            .onChange(of: phase) { _, value in
                if value == .active { discovery.refresh() }
                if value == .background { try? profiles.save() }
            }
        }
    }
}
