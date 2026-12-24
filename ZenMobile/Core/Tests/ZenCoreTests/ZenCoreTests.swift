import XCTest
@testable import ZenCore

final class ZenCoreTests: XCTestCase {
    func testBridgeOriginAndPayload() {
        XCTAssertTrue(BridgePolicy.allows(scheme: "https", host: BridgePolicy.studioHost, port: 443, mainFrame: true))
        XCTAssertFalse(BridgePolicy.allows(scheme: "http", host: BridgePolicy.studioHost, port: 80, mainFrame: true))
        XCTAssertFalse(BridgePolicy.allows(scheme: "https", host: BridgePolicy.studioHost + ".example.org", port: 443, mainFrame: true))
        XCTAssertFalse(BridgePolicy.allows(scheme: "https", host: BridgePolicy.studioHost, port: 444, mainFrame: true))
        XCTAssertFalse(BridgePolicy.allows(scheme: "https", host: BridgePolicy.studioHost, port: 443, mainFrame: false))
        XCTAssertEqual(BridgePolicy.method(for: ["version": 1, "method": "capabilities"]), .capabilities)
        XCTAssertNil(BridgePolicy.method(for: ["version": 2, "method": "capabilities"]))
        XCTAssertNil(BridgePolicy.method(for: ["version": 1, "method": "writeRaw"]))
        XCTAssertNil(BridgePolicy.method(for: ["version": 1, "method": "ping", "extra": true]))
    }
    func testCapabilitiesDoNotInventTransport() {
        XCTAssertFalse(CapabilityCatalog.canProgramZen)
        XCTAssertEqual(CapabilityCatalog.all.filter { $0.status == .observable }.count, 2)
        XCTAssertEqual(CapabilityCatalog.all.first { $0.id == "hid" }?.status, .unsupported)
    }
    func testOfflineProfile() throws {
        let original = LocalProfile(name: "Profile", script: "local text")
        let data = try JSONEncoder().encode(original)
        XCTAssertEqual(try JSONDecoder().decode(LocalProfile.self, from: data).validated(), original)
        XCTAssertThrowsError(try LocalProfile(slotNotes: []).validated())
        XCTAssertThrowsError(try LocalProfile(name: "").validated())
    }
    func testSanitizedReport() throws {
        let report = DiagnosticReport(os: "iOS", accessoryCount: 1, controllerCount: 2, officialPageStatus: "loaded", events: ["controller connected"])
        let json = String(decoding: try JSONEncoder().encode(report), as: UTF8.self)
        for field in ["serialNumber", "token", "password", "cookie", "deviceID"] {
            XCTAssertFalse(json.contains(field))
        }
    }
}
