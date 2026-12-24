import Foundation
import Combine
import GameController
import ExternalAccessory

struct AccessorySummary: Identifiable, Equatable {
    let id: String
    let name: String
    let manufacturer: String
    let protocols: [String]
    let reportedFirmware: String
}
struct ControllerSummary: Identifiable, Equatable {
    let id: String
    let name: String
    let extended: Bool
}
struct ControllerReading: Equatable {
    var leftX: Float = 0
    var leftY: Float = 0
    var rightX: Float = 0
    var rightY: Float = 0
    var leftTrigger: Float = 0
    var rightTrigger: Float = 0
    var buttons: [String] = []
    var available = false
}
@MainActor
final class DeviceDiscovery: ObservableObject {
    @Published private(set) var accessories: [AccessorySummary] = []
    @Published private(set) var controllers: [ControllerSummary] = []
    @Published private(set) var reading = ControllerReading()
    private var observers: [NSObjectProtocol] = []
    private var controllerIDs: [ObjectIdentifier: String] = [:]
    private var controllerByID: [String: GCController] = [:]
    var event: ((String) -> Void)?
    @Published var selectedControllerID: String?
    init() {
        EAAccessoryManager.shared().registerForLocalNotifications()
        let events: [(Notification.Name, String)] = [
            (.EAAccessoryDidConnect, "Accessory connected"),
            (.EAAccessoryDidDisconnect, "Accessory disconnected"),
            (.GCControllerDidConnect, "Controller connected"),
            (.GCControllerDidDisconnect, "Controller disconnected")
        ]
        for (name, label) in events {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.event?(label); self?.refresh() }
            })
        }
        refresh()
    }
    deinit { observers.forEach { NotificationCenter.default.removeObserver($0) } }
    func refresh() {
        accessories = EAAccessoryManager.shared().connectedAccessories.map {
            AccessorySummary(id: String($0.connectionID), name: $0.name, manufacturer: $0.manufacturer,
                             protocols: $0.protocolStrings, reportedFirmware: $0.firmwareRevision)
        }
        let current = GCController.controllers()
        let live = Set(current.map { ObjectIdentifier($0) })
        controllerIDs = controllerIDs.filter { live.contains($0.key) }
        controllerByID.removeAll(keepingCapacity: true)
        controllers = current.map { controller in
            let key = ObjectIdentifier(controller)
            let id = controllerIDs[key] ?? UUID().uuidString
            controllerIDs[key] = id
            controllerByID[id] = controller
            return ControllerSummary(id: id, name: controller.vendorName ?? "System-recognized controller", extended: controller.extendedGamepad != nil)
        }
        if selectedControllerID.flatMap({ controllerByID[$0] }) == nil { selectedControllerID = controllers.first?.id }
        poll()
    }
    func poll() {
        guard let id = selectedControllerID, let gamepad = controllerByID[id]?.extendedGamepad else {
            if reading.available { reading = ControllerReading() }; return
        }
        let buttons: [(String, GCControllerButtonInput)] = [
            ("A", gamepad.buttonA), ("B", gamepad.buttonB), ("X", gamepad.buttonX), ("Y", gamepad.buttonY),
            ("L1", gamepad.leftShoulder), ("R1", gamepad.rightShoulder), ("Up", gamepad.dpad.up), ("Down", gamepad.dpad.down), ("Left", gamepad.dpad.left), ("Right", gamepad.dpad.right)
        ]
        let next = ControllerReading(leftX: gamepad.leftThumbstick.xAxis.value, leftY: gamepad.leftThumbstick.yAxis.value,
          rightX: gamepad.rightThumbstick.xAxis.value, rightY: gamepad.rightThumbstick.yAxis.value,
          leftTrigger: gamepad.leftTrigger.value, rightTrigger: gamepad.rightTrigger.value,
          buttons: buttons.filter { $0.1.isPressed }.map { $0.0 }, available: true)
        if next != reading { reading = next }
    }
}
