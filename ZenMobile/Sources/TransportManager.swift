import Foundation
import ZenCore

protocol ProgrammingTransport: Sendable {
    var identifier: String { get }
    func connect() async throws
    func disconnect() async
}
struct AccessoryTransport: ProgrammingTransport {
    let identifier = "externalaccessory"
    func connect() async throws { try Task.checkCancellation(); throw TransportError.unsupported }
    func disconnect() async {}
}
struct NetworkTransport: ProgrammingTransport {
    let identifier = "network"
    func connect() async throws { try Task.checkCancellation(); throw TransportError.unsupported }
    func disconnect() async {}
}
actor DeviceSession {
    enum State: Equatable { case disconnected, connecting, connected, unavailable }
    private(set) var state: State = .disconnected
    func connect(using transport: any ProgrammingTransport) async throws {
        state = .connecting
        do { try await transport.connect(); state = .connected }
        catch { state = .unavailable; throw error }
    }
    func disconnect(using transport: any ProgrammingTransport) async { await transport.disconnect(); state = .disconnected }
}
struct TransportManager {
    let capabilities = CapabilityCatalog.all
    let session = DeviceSession()
    var canProgramZen: Bool { CapabilityCatalog.canProgramZen }
}
