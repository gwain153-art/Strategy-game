import SwiftUI
import WebKit
import UIKit

/// Owns the web view that runs index.html, and the native side of the bridge.
@MainActor
final class GameController: NSObject, ObservableObject, WKScriptMessageHandler, UIScrollViewDelegate {
    let store = SaveStore()
    private(set) lazy var webView: WKWebView = makeWebView()

    private let selection = UISelectionFeedbackGenerator()
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notify = UINotificationFeedbackGenerator()

    private func bundledScript(_ name: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: "js"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        return text
    }

    private func makeWebView() -> WKWebView {
        let content = WKUserContentController()
        let start = bundledScript("bridge-start").replacingOccurrences(of: "__SEED__", with: store.seedJSON())
        content.addUserScript(WKUserScript(source: start, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.addUserScript(WKUserScript(source: bundledScript("bridge-end"), injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        content.add(WeakHandler(self), name: "fc")

        let config = WKWebViewConfiguration()
        config.userContentController = content
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.suppressesIncrementalRendering = true

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isOpaque = false
        wv.backgroundColor = UIColor(red: 0x10 / 255, green: 0x14 / 255, blue: 0x18 / 255, alpha: 1)
        wv.scrollView.backgroundColor = wv.backgroundColor
        wv.scrollView.isScrollEnabled = false
        wv.scrollView.bounces = false
        wv.scrollView.contentInsetAdjustmentBehavior = .never
        wv.scrollView.delegate = self
        wv.allowsLinkPreview = false
        wv.allowsBackForwardNavigationGestures = false
        #if DEBUG
        if #available(iOS 16.4, *) { wv.isInspectable = true }  // Safari > Develop on your Mac
        #endif

        if let index = Bundle.main.url(forResource: "index", withExtension: "html") {
            wv.loadFileURL(index, allowingReadAccessTo: Bundle.main.bundleURL)
        } else {
            wv.loadHTMLString("<body style='background:#101418;color:#dde5ec;font:16px -apple-system;padding:40px'>index.html is missing from the app bundle.</body>", baseURL: nil)
        }
        return wv
    }

    // Stop iOS zooming the page; the game handles pinch itself.
    func viewForZooming(in scrollView: UIScrollView) -> UIView? { nil }

    func pauseAndSave() {
        webView.evaluateJavaScript("window.FCNative && FCNative.pauseAndSave && FCNative.pauseAndSave()", completionHandler: nil)
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["t"] as? String else { return }
        switch type {
        case "set":
            if let k = body["k"] as? String, let v = body["v"] as? String { store.set(k, v) }
        case "del":
            if let k = body["k"] as? String { store.remove(k) }
        case "hap":
            haptic(body["k"] as? String ?? "")
        default:
            break
        }
    }

    private func haptic(_ kind: String) {
        switch kind {
        case "selection": selection.selectionChanged()
        case "light": light.impactOccurred()
        case "medium": medium.impactOccurred()
        case "heavy": heavy.impactOccurred()
        case "success", "win": notify.notificationOccurred(.success)
        case "warning": notify.notificationOccurred(.warning)
        case "error", "lose": notify.notificationOccurred(.error)
        default: break
        }
    }
}

/// WKUserContentController holds its handlers strongly; this stops a retain cycle.
@MainActor
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        target?.userContentController(c, didReceive: m)
    }
}

struct GameView: UIViewRepresentable {
    let controller: GameController
    func makeUIView(context: Context) -> WKWebView { controller.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
