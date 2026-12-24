import SwiftUI
import Combine
import ZenCore

struct DashboardView: View {
    @ObservedObject var discovery: DeviceDiscovery
    @ObservedObject var diagnostics: DeviceDiagnostics
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("ZENMOBILE").font(.caption.weight(.semibold)).tracking(4).foregroundStyle(.secondary)
                                Text("Regular Zen").font(.largeTitle.bold())
                            }
                            Spacer()
                            Image(systemName: "cable.connector").font(.system(size: 40, weight: .light)).foregroundStyle(.teal)
                        }
                        HStack(spacing: 8) {
                            Circle().fill(.orange).frame(width: 8, height: 8)
                            Text("Programming connection unavailable").font(.subheadline.weight(.semibold))
                        }
                        Text("iPhone does not expose the Zen PROG-port transport. Controller input and accessory visibility are checked independently.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 16)
                }
                Section("Connection manager") {
                    Button {
                        discovery.refresh(); diagnostics.log("Discovery refreshed")
                    } label: { Label("Refresh system discovery", systemImage: "arrow.clockwise") }
                    LabeledContent("Accessories", value: String(discovery.accessories.count))
                    LabeledContent("Game controllers", value: String(discovery.controllers.count))
                    NavigationLink("Supported transports") { CapabilityView() }
                }
                Section("Accessories reported by iOS") {
                    if discovery.accessories.isEmpty { Text("No ExternalAccessory objects exposed").foregroundStyle(.secondary) }
                    ForEach(discovery.accessories) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.name).font(.headline)
                            Text(item.manufacturer).font(.caption).foregroundStyle(.secondary)
                            if !item.reportedFirmware.isEmpty { Text("Accessory-reported firmware: " + item.reportedFirmware).font(.caption) }
                            Text(item.protocols.isEmpty ? "No protocols advertised" : item.protocols.joined(separator: ", ")).font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Controller input") {
                    if discovery.controllers.isEmpty { Text("No controller currently recognized").foregroundStyle(.secondary) }
                    ForEach(discovery.controllers) { controller in
                        HStack { Image(systemName: "gamecontroller"); Text(controller.name); Spacer()
                            Text(controller.extended ? "Extended" : "Other").font(.caption).foregroundStyle(.secondary) }
                    }
                    NavigationLink("Live controller diagnostics") { LiveControllerView(discovery: discovery) }
                }
                Section {
                    ForEach(["Read Zen firmware and settings", "Program memory slots", "Device backup and firmware update"], id: \.self) {
                        Label($0, systemImage: "lock").foregroundStyle(.secondary)
                    }
                    Link("Manufacturer’s desktop setup", destination: URL(string: "https://guide.cronus.support/")!)
                } header: { Text("Device operation availability") } footer: {
                    Text("Never interprets a detected controller as a detected Zen PROG interface. No device writes are performed.")
                }
            }
            .navigationTitle("Devices")
        }
    }
}
struct CapabilityView: View {
    var body: some View {
        List(CapabilityCatalog.all) { cap in
            VStack(alignment: .leading, spacing: 7) {
                HStack { Text(cap.name).font(.headline); Spacer(); Text(cap.status == .observable ? "Observable" : "Unavailable").font(.caption.weight(.medium))
                    .foregroundStyle(cap.status == .observable ? Color.teal : Color.secondary) }
                Text(cap.detail).font(.footnote).foregroundStyle(.secondary)
            }.padding(.vertical, 5)
        }.navigationTitle("Transport capabilities")
    }
}
struct LiveControllerView: View {
    @ObservedObject var discovery: DeviceDiscovery
    let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    var body: some View {
        List {
            Section("Input source") {
                if discovery.controllers.isEmpty { Text("Connect an iOS-supported controller to begin.").foregroundStyle(.secondary) }
                else {
                    Picker("Controller", selection: $discovery.selectedControllerID) {
                        ForEach(discovery.controllers) { c in Text(c.name).tag(Optional(c.id)) }
                    }
                }
            }
            if discovery.reading.available {
                let r = discovery.reading
                Section("Analog sticks") {
                    HStack(spacing: 18) {
                        StickView(name: "Left", x: r.leftX, y: r.leftY)
                        StickView(name: "Right", x: r.rightX, y: r.rightY)
                    }.frame(maxWidth: .infinity)
                }
                Section("Triggers") {
                    ProgressView("Left", value: Double(r.leftTrigger)).tint(.teal)
                    ProgressView("Right", value: Double(r.rightTrigger)).tint(.teal)
                }
                Section("Pressed buttons") { Text(r.buttons.isEmpty ? "None" : r.buttons.joined(separator: "  •  ")).font(.body.monospaced()) }
            } else { Section { Text("No extended gamepad readings available.").foregroundStyle(.secondary) } }
            Section { Text("These values come from GameController, a public iOS input interface. They are not Zen programming reports.").font(.footnote).foregroundStyle(.secondary) }
        }.navigationTitle("Controller monitor").onReceive(timer) { _ in discovery.poll() }
        .onAppear { discovery.refresh() }
    }
}
struct StickView: View {
    let name: String; let x: Float; let y: Float
    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { proxy in
                let side = min(proxy.size.width, proxy.size.height)
                ZStack {
                    Circle().stroke(.secondary.opacity(0.45), lineWidth: 1)
                    Path { path in path.move(to: CGPoint(x: side/2, y: 4)); path.addLine(to: CGPoint(x: side/2, y: side-4)); path.move(to: CGPoint(x: 4, y: side/2)); path.addLine(to: CGPoint(x: side-4, y: side/2)) }.stroke(.secondary.opacity(0.3))
                    Circle().fill(.teal).frame(width: 14, height: 14)
                        .offset(x: CGFloat(max(-1, min(1, x))) * (side/2-10), y: -CGFloat(max(-1, min(1, y))) * (side/2-10))
                }.frame(width: side, height: side)
            }.aspectRatio(1, contentMode: .fit)
            Text(name).font(.headline)
            Text(String(format:"%.2f / %.2f",x,y)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
        }.accessibilityElement(children: .combine)
    }
}
