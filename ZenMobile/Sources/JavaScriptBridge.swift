import Foundation
import WebKit
import ZenCore

@MainActor
final class JavaScriptBridge: NSObject, WKScriptMessageHandlerWithReply {
    let diagnostics: DeviceDiagnostics
    init(diagnostics: DeviceDiagnostics) { self.diagnostics = diagnostics }
    static let injection = """
    (() => {
      if (window !== window.top || location.origin !== 'https://zenstudio.collectivemindsstore.com') return;
      if (Object.prototype.hasOwnProperty.call(window, 'ZenMobile')) return;
      const request = method => {
        let timer;
        return Promise.race([
          window.webkit.messageHandlers.zenMobile.postMessage({version:1, method}),
          new Promise((_, reject) => {timer=setTimeout(() => reject(new Error('ZenMobile bridge timeout')), 4000);})
        ]).finally(() => clearTimeout(timer));
      };
      const native = Object.freeze({capabilities:()=>request('capabilities'), ping:()=>request('ping'),
        requestDevice:()=>request('requestDevice'), getDevices:()=>request('getDevices')});
      Object.defineProperty(window,'ZenMobile',{value:native,writable:false,configurable:false});
    })();
    """
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        let origin = message.frameInfo.securityOrigin
        guard BridgePolicy.allows(scheme: origin.protocol, host: origin.host, port: origin.port, mainFrame: message.frameInfo.isMainFrame) else {
            diagnostics.log("Bridge origin rejected"); replyHandler(nil, "Origin not allowed"); return
        }
        guard let object = message.body as? [String: Any], let method = BridgePolicy.method(for: object) else {
            diagnostics.log("Invalid bridge request"); replyHandler(nil, "Invalid message"); return
        }
        switch method {
        case .ping:
            diagnostics.log("Bridge ping"); replyHandler(["ok": true, "version": 1], nil)
        case .capabilities:
            diagnostics.log("Bridge capabilities")
            replyHandler(["ok": true, "programmingSupported": false, "webHID": false, "webUSB": false,
                          "controllerInput": true, "accessoryDiscovery": true], nil)
        case .requestDevice, .getDevices, .connect, .disconnect:
            diagnostics.log("Unsupported bridge operation")
            replyHandler(["ok": false, "error": ["code": "NOT_SUPPORTED", "message": TransportError.unsupported.localizedDescription]], nil)
        }
    }
}
