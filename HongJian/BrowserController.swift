import SwiftUI
import UIKit
import WebKit

enum BrowserSection {
    case none
    case home
    case search
    case messages
    case login
}

private final class WeakScriptHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}

final class BrowserController: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    static let origin = "https://www.xiaohongshu.com"

    @Published var title: String = ""
    @Published var url: URL?
    @Published var canGoBack = false
    @Published var isLoading = false
    @Published var progress: Double = 0
    @Published var loggedIn = false
    @Published private(set) var section: BrowserSection = .none

    let webView: WKWebView
    private let settings: AppSettings
    private var observations: [NSKeyValueObservation] = []

    init(settings: AppSettings) {
        self.settings = settings
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let contentController = config.userContentController
        contentController.addUserScript(
            WKUserScript(
                source: BrowserController.filterScript,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            )
        )

        webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        contentController.add(WeakScriptHandler(self), name: "hj")

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 86, right: 0)
        webView.scrollView.verticalScrollIndicatorInsets = UIEdgeInsets(top: 0, left: 0, bottom: 86, right: 0)

        observations = [
            webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
                DispatchQueue.main.async {
                    self?.title = webView.title ?? ""
                }
            },
            webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
                DispatchQueue.main.async {
                    self?.url = webView.url
                }
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] webView, _ in
                DispatchQueue.main.async {
                    self?.canGoBack = webView.canGoBack
                }
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] webView, _ in
                DispatchQueue.main.async {
                    self?.isLoading = webView.isLoading
                }
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                DispatchQueue.main.async {
                    self?.progress = webView.estimatedProgress
                }
            },
        ]
    }

    // MARK: - Navigation actions

    func load(_ url: URL?) {
        guard let url else { return }
        webView.load(URLRequest(url: url))
    }

    func loadHome() {
        section = .home
        load(URL(string: "\(BrowserController.origin)/explore"))
    }

    func loadHomeIfNeeded() {
        if section != .home || webView.url == nil {
            loadHome()
        }
    }

    func loadMessagesIfNeeded() {
        if section != .messages || webView.url == nil {
            section = .messages
            load(URL(string: "\(BrowserController.origin)/notification"))
        }
    }

    func loadLogin() {
        section = .login
        load(URL(string: "\(BrowserController.origin)/login"))
    }

    func search(_ term: String) {
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        section = .search
        var components = URLComponents(string: "\(BrowserController.origin)/search_result")
        components?.queryItems = [
            URLQueryItem(name: "keyword", value: trimmed),
            URLQueryItem(name: "source", value: "web_search_result_notes"),
        ]
        load(components?.url)
    }

    /// 回到专注模式的搜索首页（不加载推荐流）。
    func clearToFocusLanding() {
        section = .none
        webView.stopLoading()
    }

    func goBack() {
        if webView.canGoBack {
            webView.goBack()
        }
    }

    func reload() {
        webView.reload()
    }

    func scrollToTop() {
        webView.evaluateJavaScript("window.scrollTo({top:0,behavior:'smooth'});", completionHandler: nil)
    }

    func clearLogin() {
        let store = webView.configuration.websiteDataStore
        let types: Set<String> = [
            WKWebsiteDataTypeCookies,
            WKWebsiteDataTypeLocalStorage,
            WKWebsiteDataTypeSessionStorage,
            WKWebsiteDataTypeIndexedDBDatabases,
            WKWebsiteDataTypeWebSQLDatabases,
            WKWebsiteDataTypeDiskCache,
            WKWebsiteDataTypeMemoryCache,
        ]
        store.removeData(ofTypes: types, modifiedSince: .distantPast) { [weak self] in
            DispatchQueue.main.async {
                self?.loggedIn = false
                self?.loadHome()
            }
        }
    }

    func clearCache() {
        let store = webView.configuration.websiteDataStore
        store.removeData(
            ofTypes: [WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache],
            modifiedSince: .distantPast
        ) { [weak self] in
            DispatchQueue.main.async {
                self?.webView.reload()
            }
        }
    }

    func pushFilterConfig() {
        let config: [String: Any] = [
            "keywords": settings.keywords,
            "hidePromo": settings.hidePromo,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: config),
              let json = String(data: data, encoding: .utf8) else { return }
        let js = "window.__hjCfg = \(json); if (window.__hjApply) { window.__hjApply(); }"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    private func refreshLoginState() {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            let names: Set<String> = ["web_session", "web_session_id", "access-token-creator", "x-user-id"]
            let logged = cookies.contains { names.contains($0.name) && !$0.value.isEmpty }
            DispatchQueue.main.async {
                guard let self else { return }
                if self.loggedIn != logged {
                    self.loggedIn = logged
                }
            }
        }
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pushFilterConfig()
        refreshLoginState()
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let target = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        let scheme = target.scheme?.lowercased() ?? ""
        let host = target.host?.lowercased() ?? ""

        if scheme == "http" || scheme == "https" {
            if host.hasSuffix("xiaohongshu.com") || host.hasSuffix("xhslink.com") {
                decisionHandler(.allow)
            } else {
                UIApplication.shared.open(target, options: [:], completionHandler: nil)
                decisionHandler(.cancel)
            }
            return
        }
        if scheme == "about" || scheme == "blob" || scheme == "data" || scheme == "javascript" {
            decisionHandler(.allow)
            return
        }
        // xhsdiscover://... 这类小红书 App 深链：尽量转成网页地址继续在站内打开。
        if scheme == "xhsdiscover" {
            let raw = target.absoluteString
            if let range = raw.range(of: "https://") ?? raw.range(of: "http://") {
                let candidate = String(raw[range.lowerBound...])
                if let next = URL(string: candidate), (next.host ?? "").hasSuffix("xiaohongshu.com") {
                    webView.load(URLRequest(url: next))
                }
            }
        }
        decisionHandler(.cancel)
    }

    // MARK: - WKUIDelegate

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let target = navigationAction.request.url {
            webView.load(URLRequest(url: target))
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
        topViewController()?.present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
        topViewController()?.present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { field in field.text = defaultText }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { [weak alert] _ in
            completionHandler(alert?.textFields?.first?.text)
        })
        topViewController()?.present(alert, animated: true)
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        // 预留：网页侧通过 window.webkit.messageHandlers.hj.postMessage 回传状态。
    }

    private func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        let window = windows.first { $0.isKeyWindow } ?? windows.first
        var vc = window?.rootViewController
        while let presented = vc?.presentedViewController {
            vc = presented
        }
        return vc
    }

    // MARK: - Injected filter script

    private static let filterScript = """
    (function () {
      if (window.__hjInstalled) { return; }
      window.__hjInstalled = true;
      window.__hjCfg = window.__hjCfg || { keywords: [], hidePromo: false };
      function normalize(s) { return (s || '').toLowerCase(); }
      function apply() {
        var cfg = window.__hjCfg || {};
        var keywords = (cfg.keywords || []).map(normalize).filter(Boolean);
        var hidePromo = !!cfg.hidePromo;
        var cards = document.querySelectorAll('section.note-item, .note-item, .note-item[data-index]');
        for (var i = 0; i < cards.length; i++) {
          var el = cards[i];
          if (el.closest('.note-detail, .note-detail-mask, .comment-item, .comments-container')) { continue; }
          var text = normalize(el.innerText || '');
          var hide = false;
          for (var j = 0; j < keywords.length; j++) {
            if (keywords[j] && text.indexOf(keywords[j]) >= 0) { hide = true; break; }
          }
          if (!hide && hidePromo) {
            if (text.indexOf('赞助') >= 0 || text.indexOf('广告') >= 0 || el.querySelector('[class*="ad-"], [class*="promo"], [class*="sponsor"]')) {
              hide = true;
            }
          }
          if (hide) {
            if (!el.dataset.hjHidden) {
              el.dataset.hjHidden = '1';
              el.style.setProperty('display', 'none', 'important');
            }
          } else if (el.dataset.hjHidden) {
            delete el.dataset.hjHidden;
            el.style.removeProperty('display');
          }
        }
      }
      window.__hjApply = apply;
      var timer = null;
      var observer = new MutationObserver(function () {
        clearTimeout(timer);
        timer = setTimeout(apply, 120);
      });
      if (document.body) {
        observer.observe(document.body, { childList: true, subtree: true });
      }
      apply();
    })();
    """
}
