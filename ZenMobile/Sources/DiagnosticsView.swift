import SwiftUI
import Foundation
import UIKit
import ZenCore

struct DiagnosticsView: View {
    @ObservedObject var discovery: DeviceDiscovery
    @ObservedObject var diagnostics: DeviceDiagnostics
    @State private var exporting = false
    @State private var document = ExportDocument()
    @State private var alert = false
    private func availability(_ value: Bool?) -> String { value.map { $0 ? "Present" : "Absent" } ?? "Not tested" }
    var body: some View {
        NavigationStack {
            List {
                Section("System capability") {
                    LabeledContent("OS", value: UIDevice.current.systemName + " " + UIDevice.current.systemVersion)
                    LabeledContent("Zen programming transport", value: "Unavailable")
                    LabeledContent("Accessories", value: String(discovery.accessories.count))
                    LabeledContent("Controllers", value: String(discovery.controllers.count))
                    NavigationLink("Public transport capability report") { CapabilityView() }
                }
                Section("Studio browser session") {
                    LabeledContent("Official page", value: diagnostics.webStatus)
                    LabeledContent("navigator.hid", value: availability(diagnostics.webHID))
                    LabeledContent("navigator.usb", value: availability(diagnostics.webUSB))
                    LabeledContent("Capability bridge", value: diagnostics.bridgeVerified ? "Self-test passed" : "Not verified")
                    Text("Open the Studio tab to run the origin-validated bridge self-test. Browser load is not a hardware test.").font(.footnote).foregroundStyle(.secondary)
                }
                Section("Connection activity") {
                    if diagnostics.events.isEmpty { Text("No events recorded").foregroundStyle(.secondary) }
                    ForEach(Array(diagnostics.events.enumerated()), id: \.offset) { _, value in Text(value).font(.subheadline) }
                }
                Section {
                    Button {
                        do { document = ExportDocument(data: try diagnostics.report(discovery: discovery)); exporting = true }
                        catch { alert = true }
                    } label: { Label("Export sanitized diagnostic report", systemImage: "square.and.arrow.up") }
                } footer: { Text("Export includes only capabilities, counts and allowlisted event categories. No device identifiers, serial numbers, credentials, URLs or user files.") }
            }.navigationTitle("Diagnostics")
            .toolbar { Button { discovery.refresh(); diagnostics.log("Discovery refreshed") } label: { Image(systemName: "arrow.clockwise") }.accessibilityLabel("Refresh") }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "ZenMobile-diagnostics.json") { result in
            if case .failure = result { alert = true }
        }
        .alert("Report could not be exported", isPresented: $alert) { Button("OK", role: .cancel) {} }
    }
}
struct SettingsView: View {
    @Binding var theme: String
    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") { Picker("Theme", selection: $theme) {
                    Text("System").tag("system"); Text("Light").tag("light"); Text("Dark").tag("dark")
                } }
                Section("Official resources") {
                    Link("Zen Studio Live", destination: BridgePolicy.studioURL)
                    Link("Cronus Zen Guide", destination: URL(string: "https://guide.cronus.support/")!)
                    Link("Manufacturer downloads", destination: URL(string: "https://collectivemindsstore.com/pages/downloads/")!)
                }
                Section("Privacy & compatibility") {
                    Text("No Apple Account sign-in, pairing file, private USB entitlement, telemetry or third-party device bridge is required by ZenMobile.")
                    Text("The official content is provided by Collective Minds. Program the regular Zen using a supported desktop Chromium browser and manufacturer instructions. This app does not initiate firmware writes.")
                        .foregroundStyle(.secondary)
                }
                Section("About") { LabeledContent("Version", value: "0.1.0"); Text("ZenMobile is an independent companion and is not affiliated with Collective Minds.").font(.footnote) }
            }.navigationTitle("Settings")
        }
    }
}
