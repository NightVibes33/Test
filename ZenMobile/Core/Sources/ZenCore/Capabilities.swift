import Foundation

public enum TransportStatus: String, Codable, Sendable { case observable, unsupported }
public struct TransportCapability: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let name: String
    public let status: TransportStatus
    public let detail: String
    public init(_ id: String, _ name: String, _ status: TransportStatus, _ detail: String) {
        self.id = id; self.name = name; self.status = status; self.detail = detail
    }
}
public enum TransportError: LocalizedError, Equatable, Sendable {
    case unsupported, invalidRequest, cancelled
    public var errorDescription: String? {
        switch self {
        case .unsupported: return "No supported Cronus Zen programming transport on this iPhone."
        case .invalidRequest: return "Invalid request."
        case .cancelled: return "The request was cancelled."
        }
    }
}
public enum BridgeMethod: String, CaseIterable, Sendable { case capabilities, ping, requestDevice, getDevices, connect, disconnect }
public struct BridgePolicy {
    public static let studioHost = "zenstudio.collectivemindsstore.com"
    public static let studioURL = URL(string: "https://" + studioHost + "/")!
    public static func allows(scheme: String, host: String, port: Int?, mainFrame: Bool) -> Bool {
        mainFrame && scheme.lowercased() == "https" && host.lowercased() == studioHost &&
        (port == nil || port == 0 || port == 443)
    }
    public static func method(for object: [String: Any]) -> BridgeMethod? {
        guard Set(object.keys) == ["version", "method"], let version = object["version"] as? Int,
              version == 1, let name = object["method"] as? String, name.utf8.count <= 40 else { return nil }
        return BridgeMethod(rawValue: name)
    }
}
public enum CapabilityCatalog {
    public static let all = [
        TransportCapability("gamecontroller", "Game Controller", .observable, "Read system-recognized controller buttons and axes. This is not Zen PROG access."),
        TransportCapability("externalaccessory", "External Accessory", .observable, "List accessories and advertised protocols exposed by iOS; a manufacturer-authorized protocol is required for communication."),
        TransportCapability("hid", "Raw USB HID / WebHID", .unsupported, "No public general-purpose iPhone HID programming API; a JavaScript shim cannot provide USB access."),
        TransportCapability("usb", "USB / WebUSB", .unsupported, "USBDriverKit is not available for iPhone."),
        TransportCapability("ble", "Bluetooth programming", .unsupported, "No manufacturer-documented BLE programming service for regular Zen was established."),
        TransportCapability("network", "Network programming", .unsupported, "No documented direct programming protocol for the regular Zen was established.")
    ]
    public static var canProgramZen: Bool { false }
}
public struct LocalProfile: Codable, Equatable, Sendable {
    public var name: String
    public var slotNotes: [String]
    public var script: String
    public init(name: String = "My profile", slotNotes: [String] = Array(repeating: "", count: 8), script: String = "") {
        self.name = name; self.slotNotes = slotNotes; self.script = script
    }
    public func validated() throws -> LocalProfile {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              name.utf8.count <= 120, slotNotes.count == 8,
              slotNotes.allSatisfy({ $0.utf8.count <= 500 }), script.utf8.count <= 1_000_000 else { throw TransportError.invalidRequest }
        return self
    }
}
public struct DiagnosticReport: Codable, Sendable {
    public let app: String
    public let os: String
    public let capabilities: [TransportCapability]
    public let accessoryCount: Int
    public let controllerCount: Int
    public let officialPageStatus: String
    public let events: [String]
    public init(os: String, accessoryCount: Int, controllerCount: Int, officialPageStatus: String, events: [String]) {
        self.app = "ZenMobile"; self.os = os; self.capabilities = CapabilityCatalog.all
        self.accessoryCount = accessoryCount; self.controllerCount = controllerCount
        self.officialPageStatus = officialPageStatus; self.events = events
    }
}
