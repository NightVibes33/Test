import SwiftUI
import WebKit
import ZenCore

@MainActor
final class StudioModel: ObservableObject {
    @Published var loading = false
    @Published var errorMessage: String?
    @Published var pageTitle = "Zen Studio Live"
    let diagnostics: DeviceDiagnostics
    lazy var bridge = JavaScriptBridge(diagnostics: diagnostics)
    lazy var coordinator = StudioNavigation(model: self)
    lazy var webView: WKWebView = {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.userContentController.addUserScript(WKUserScript(source: JavaScriptBridge.injection, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.addScriptMessageHandler(bridge, contentWorld: .page, name: "zenMobile")
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = coordinator
        view.allowsBackForwardNavigationGestures = true
        return view
    }()
    private var started = false
    init(diagnostics: DeviceDiagnostics) { self.diagnostics = diagnostics }
    func start() { guard !started else { return }; started = true; loadHome() }
    func loadHome() {
        errorMessage = nil; loading = true
        webView.load(URLRequest(url: BridgePolicy.studioURL, timeoutInterval: 30))
    }
    func reload() { errorMessage = nil; if webView.url == nil { loadHome() } else { webView.reload() } }
    func verifyBridge() {
        guard let url = webView.url, BridgePolicy.allows(scheme: url.scheme ?? "", host: url.host ?? "", port: url.port, mainFrame: true) else { return }
        let body = """
        const pageHID = typeof navigator.hid !== 'undefined';
        const pageUSB = typeof navigator.usb !== 'undefined';
        const n = window.ZenMobile;
        if (!n) return {bridge:false,hid:pageHID,usb:pageUSB};
        const reply = await n.ping();
        const caps = await n.capabilities();
        const blocked = await n.requestDevice();
        return {bridge:reply.ok === true && caps.programmingSupported === false && blocked.ok === false,
                hid:pageHID, usb:pageUSB};
        """
        webView.callAsyncJavaScript(body, arguments: [:], in: nil, contentWorld: .page) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case .success(let value):
                    let dict = value as? [String: Any]
                    self.diagnostics.webHID = dict?["hid"] as? Bool
                    self.diagnostics.webUSB = dict?["usb"] as? Bool
                    self.diagnostics.bridgeVerified = dict?["bridge"] as? Bool == true
                    self.diagnostics.log(self.diagnostics.bridgeVerified ? "Bridge self-test passed" : "Bridge self-test failed")
                case .failure:
                    self.diagnostics.bridgeVerified = false; self.diagnostics.log("Bridge self-test failed")
                }
            }
        }
    }
}
@MainActor
final class StudioNavigation: NSObject, WKNavigationDelegate {
    weak var model: StudioModel?
    init(model: StudioModel) { self.model = model }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.cancel); return }
        let top = navigationAction.targetFrame?.isMainFrame ?? true
        if !top { decisionHandler(.allow); return }
        guard BridgePolicy.allows(scheme: url.scheme ?? "", host: url.host ?? "", port: url.port, mainFrame: true) else {
            model?.diagnostics.log("Studio navigation blocked"); decisionHandler(.cancel); return
        }
        guard navigationAction.targetFrame != nil else { decisionHandler(.cancel); return }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        model?.loading = true; model?.errorMessage = nil
        model?.diagnostics.webStatus = "Loading"; model?.diagnostics.log("Studio loading")
        model?.diagnostics.bridgeVerified = false; model?.diagnostics.webHID = nil; model?.diagnostics.webUSB = nil
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        model?.loading = false; model?.pageTitle = webView.title ?? "Zen Studio Live"
        model?.diagnostics.webStatus = "Page loaded"; model?.diagnostics.log("Studio loaded")
        model?.verifyBridge()
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { fail(error) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { fail(error) }
    private func fail(_ error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        model?.loading = false; model?.errorMessage = "The official site could not be loaded in WKWebView."
        model?.diagnostics.webStatus = "Load failed"; model?.diagnostics.log("Studio failed to load")
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        model?.loading = false; model?.errorMessage = "The web process ended. Reload to recover."
        model?.diagnostics.webStatus = "Web process ended"; model?.diagnostics.log("Studio process terminated")
    }
}
struct ZenWebView: UIViewRepresentable {
    @ObservedObject var model: StudioModel
    func makeUIView(context: Context) -> WKWebView { model.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
struct StudioView: View {
    @ObservedObject var model: StudioModel
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Label("Official workspace • PROG communication unavailable on iPhone", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote).foregroundStyle(.orange).frame(maxWidth: .infinity, alignment: .leading).padding(12)
                    .background(.ultraThinMaterial)
                if model.loading { ProgressView().progressViewStyle(.linear) }
                ZenWebView(model: model)
                if let error = model.errorMessage {
                    VStack(spacing: 10) { Text(error).font(.footnote); Button("Reload Studio") { model.reload() }.buttonStyle(.borderedProminent) }.padding()
                }
            }
            .navigationTitle("Studio").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { model.reload() } label: { Image(systemName: "arrow.clockwise") }.accessibilityLabel("Reload")
                    Link(destination: BridgePolicy.studioURL) { Image(systemName: "safari") }.accessibilityLabel("Open official website")
                }
            }
            .task { model.start() }
        }
    }
}
