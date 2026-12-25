import SwiftUI
import WebKit

@main
struct CRHubApp: App {
    @State private var failed = false
    @State private var attempt = 0

    var body: some Scene {
        WindowGroup {
            ZStack {
                WebView(failed: $failed)
                    .id(attempt)
                    .ignoresSafeArea()
                if failed {
                    VStack(spacing: 12) {
                        Text("Couldn't load the app.")
                        Button("Retry") { failed = false; attempt += 1 }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
                }
            }
                .preferredColorScheme(.dark)
        }
    }
}

struct WebView: UIViewRepresentable {
    @Binding var failed: Bool

    func makeCoordinator() -> Coordinator { Coordinator(failed: $failed) }

    func makeUIView(context: Context) -> WKWebView {
        let web = WKWebView()
        web.navigationDelegate = context.coordinator
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0.059, green: 0.067, blue: 0.082, alpha: 1)
        web.scrollView.backgroundColor = web.backgroundColor
        web.scrollView.contentInsetAdjustmentBehavior = .never

        let pull = UIRefreshControl()
        pull.addTarget(context.coordinator, action: #selector(Coordinator.pulled(_:)), for: .valueChanged)
        web.scrollView.refreshControl = pull
        context.coordinator.web = web

        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "app") {
            web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            DispatchQueue.main.async { failed = true }
        }
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        weak var web: WKWebView?
        let failed: Binding<Bool>

        init(failed: Binding<Bool>) { self.failed = failed }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            if webView.url == nil || webView.url?.isFileURL == true { failed.wrappedValue = true }
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            failed.wrappedValue = true
        }

        @objc func pulled(_ sender: UIRefreshControl) {
            web?.evaluateJavaScript("refresh(); null")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { sender.endRefreshing() }
        }

        // Game links and web links open outside the app
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url, !url.isFileURL else {
                decisionHandler(.allow)
                return
            }
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
        }
    }
}
