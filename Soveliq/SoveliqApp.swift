import SwiftUI
import WebKit

@main
struct SoveliqApp: App {
    var body: some Scene {
        WindowGroup {
            Messenger().ignoresSafeArea(.container, edges: .bottom)
        }
    }
}

struct Messenger: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ChatController { ChatController() }
    func updateUIViewController(_ controller: ChatController, context: Context) {}
}

final class ChatController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let home = URL(string: "https://luma-messenger.zeinhaunted.workers.dev/")!
    private let alternate = URL(string: "https://luma-production-76bf02eb.up.railway.app/")!
    private var triedAlternate = false
    private let web = WKWebView(frame: .zero)
    private let loader = UIActivityIndicatorView(style: .large)
    private let retry = UIButton(type: .system)
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        web.navigationDelegate = self
        web.uiDelegate = self
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.bounces = false
        web.allowsLinkPreview = false
        retry.setTitle("Нет связи. Повторить", for: .normal)
        retry.addTarget(self, action: #selector(start), for: .touchUpInside)
        for item in [web, loader, retry] {
            item.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(item)
        }
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: view.topAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            retry.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            retry.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
        start()
    }
    @objc private func start() {
        retry.isHidden = true
        triedAlternate = false
        loader.startAnimating()
        web.load(URLRequest(url: home))
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let u = action.request.url, u.scheme == "https", (u.host == home.host || u.host == alternate.host),
              u.port == nil || u.port == 443, action.targetFrame?.isMainFrame == true else {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loader.stopAnimating()
        retry.isHidden = true
    }
    private func fail(_ error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        loader.stopAnimating()
        if !triedAlternate {
            triedAlternate = true
            loader.startAnimating()
            web.load(URLRequest(url: alternate))
            return
        }
        retry.isHidden = false
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { fail(error) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { fail(error) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { start() }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let prompt = UIAlertController(title: "Soveliq", message: message, preferredStyle: .alert)
        prompt.addAction(UIAlertAction(title: "Отмена", style: .cancel) { _ in completionHandler(false) })
        prompt.addAction(UIAlertAction(title: "Продолжить", style: .default) { _ in completionHandler(true) })
        present(prompt, animated: true)
    }
}
