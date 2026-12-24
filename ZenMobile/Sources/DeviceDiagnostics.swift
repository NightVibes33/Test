import Foundation
import Combine
import UIKit
import ZenCore

@MainActor
final class DeviceDiagnostics: ObservableObject {
    @Published private(set) var events: [String] = []
    @Published var webStatus = "Not opened"
    @Published var webHID: Bool?
    @Published var webUSB: Bool?
    @Published var bridgeVerified = false
    func log(_ category: String) {
        // Accept only internal enum-like categories, not URLs, page messages, identifiers or raw reports.
        let allowlist: Set<String> = ["Accessory connected", "Accessory disconnected", "Controller connected", "Controller disconnected",
            "Discovery refreshed", "Studio loading", "Studio loaded", "Studio navigation blocked", "Studio failed to load",
            "Studio process terminated", "Bridge ping", "Bridge capabilities", "Unsupported bridge operation", "Invalid bridge request",
            "Bridge origin rejected", "Bridge self-test passed", "Bridge self-test failed", "Transport unavailable", "Local profile saved"]
        guard allowlist.contains(category) else { return }
        events.insert(category, at: 0); if events.count > 150 { events.removeLast(events.count - 150) }
    }
    func report(discovery: DeviceDiscovery) throws -> Data {
        let report = DiagnosticReport(os: UIDevice.current.systemName + " " + UIDevice.current.systemVersion,
            accessoryCount: discovery.accessories.count, controllerCount: discovery.controllers.count,
            officialPageStatus: webStatus, events: events)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]; return try encoder.encode(report)
    }
}
