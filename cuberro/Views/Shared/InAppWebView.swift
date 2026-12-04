//
//  InAppWebView.swift
//  cuberro
//

import SwiftUI
import UIKit
import WebKit

struct InAppWebView: View {
    let url: URL
    var allowsWishlistSaving: Bool = true
    var title: String? = nil

    @Environment(WishlistStore.self) private var wishlist
    @Environment(AuthStore.self) private var auth
    @State private var pageTitle = "Cuberro"
    @State private var isWishlistBusy = false
    @State private var currentURL: URL?
    @State private var isLoading = false
    @State private var estimatedProgress: Double = 0
    @State private var canGoBack = false
    @State private var canGoForward = false
    @State private var loadFailed = false
    @State private var toast: AppToast?
    @State private var webView: WKWebView?
    @State private var sharePayload: SharePayload?
    @State private var toastHideTask: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            if isLoading {
                ProgressView(value: max(estimatedProgress, 0.05), total: 1)
                    .progressViewStyle(.linear)
                    .tint(CuberroTheme.accent)
                    .padding(.horizontal, 0)
            }

            ZStack(alignment: .bottom) {
                WebViewRepresentable(
                    url: url,
                    webView: $webView,
                    pageTitle: $pageTitle,
                    currentURL: $currentURL,
                    isLoading: $isLoading,
                    estimatedProgress: $estimatedProgress,
                    canGoBack: $canGoBack,
                    canGoForward: $canGoForward,
                    loadFailed: $loadFailed,
                    sessionToken: auth.token,
                    sessionUser: auth.user,
                    onBridgeMessage: handleBridgeMessage
                )
                .opacity(loadFailed ? 0 : 1)

                if loadFailed {
                    ContentUnavailableView {
                        Label("Couldn’t load page", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text("Check your connection and try again.")
                    } actions: {
                        Button("Retry") { reload() }
                            .buttonStyle(.borderedProminent)
                            .tint(CuberroTheme.accentDeep)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(CuberroTheme.background)
                }

                if let toast {
                    ToastBanner(toast: toast)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .zIndex(2)
                }
            }
        }
        .navigationTitle(title ?? pageTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    webView?.goBack()
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .disabled(!canGoBack)
                .accessibilityLabel("Back")

                Button {
                    webView?.goForward()
                } label: {
                    Image(systemName: "chevron.forward")
                }
                .disabled(!canGoForward)
                .accessibilityLabel("Forward")

                if allowsWishlistSaving && isProductPage {
                    Button(action: saveCurrentPageToWishlist) {
                        if isWishlistBusy {
                            ProgressView()
                        } else {
                            Image(systemName: isCurrentSaved ? "heart.fill" : "heart")
                                .foregroundStyle(isCurrentSaved ? .red : CuberroTheme.accentDeep)
                        }
                    }
                    .disabled(isWishlistBusy)
                    .accessibilityLabel(isCurrentSaved ? "Remove from wishlist" : "Save to wishlist")
                }

                Menu {
                    Button {
                        presentShare()
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    .disabled(shareURL == nil)

                    Button {
                        reload()
                    } label: {
                        Label("Reload", systemImage: "arrow.clockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("More")
            }
        }
        .sheet(item: $sharePayload) { payload in
            ActivityView(activityItems: payload.items)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.86), value: toast)
        .animation(.easeInOut(duration: 0.2), value: loadFailed)
    }

    private var shareURL: URL? {
        currentURL ?? url
    }

    private var isProductPage: Bool {
        CuberroTheme.isProductURL(currentURL ?? url)
    }

    private var isCurrentSaved: Bool {
        guard let currentURL else { return false }
        if wishlist.contains(url: currentURL.absoluteString) {
            return true
        }
        guard let currentSlug = WishlistItem.productSlug(from: currentURL) else {
            return false
        }
        return wishlist.items.contains {
            $0.slugOrIdFromURL == currentSlug || $0.productId == currentSlug
        }
    }

    private func reload() {
        loadFailed = false
        if let webView {
            if webView.url == nil {
                webView.load(URLRequest(url: url))
            } else {
                webView.reload()
            }
        }
    }

    private func presentShare() {
        guard let shareURL else { return }
        sharePayload = SharePayload(items: [shareURL])
    }

    private func handleBridgeMessage(_ message: BridgeMessage) {
        switch message.type {
        case "cartAdded":
            let name = cleanedName(message.name)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            showToast(
                AppToast(
                    title: "Added to bag",
                    subtitle: name,
                    style: .success
                )
            )
        case "siteWishlistAdded":
            showToast(
                AppToast(
                    title: "Saved to wishlist",
                    subtitle: cleanedName(message.name),
                    style: .success
                )
            )
        case "siteWishlistRemoved":
            showToast(
                AppToast(
                    title: "Removed from wishlist",
                    subtitle: cleanedName(message.name),
                    style: .warning
                )
            )
        case "authSession":
            guard let token = message.token, !token.isEmpty, token != auth.token else { return }
            Task { await auth.adoptWebSession(token: token, userJSON: message.user) }
        case "authCleared":
            Task { await auth.reconcileAfterWebSignOut() }
        default:
            break
        }
    }

    private func saveCurrentPageToWishlist() {
        guard let webView, isProductPage, !isWishlistBusy else { return }

        let js = """
        (function() {
          const abs = (u) => {
            try { return u ? new URL(u, location.href).href : ''; } catch(e) { return u || ''; }
          };
          const ogImage = document.querySelector('meta[property="og:image"]')?.content
            || document.querySelector('meta[name="twitter:image"]')?.content
            || document.querySelector('img')?.src
            || '';
          const ogTitle = document.querySelector('meta[property="og:title"]')?.content
            || document.title
            || 'Cuberro item';
          const priceEl = document.querySelector('[itemprop="price"]')
            || document.querySelector('meta[property="product:price:amount"]')
            || document.querySelector('[class*="price"]');
          let price = '';
          if (priceEl) {
            price = (priceEl.getAttribute('content') || priceEl.textContent || '').trim();
            price = price.replace(/\\s+/g, ' ').slice(0, 40);
          }
          return JSON.stringify({
            url: location.href,
            title: ogTitle.trim(),
            imageURL: abs(ogImage),
            price: price
          });
        })();
        """

        isWishlistBusy = true
        webView.evaluateJavaScript(js) { result, _ in
            Task { @MainActor in
                defer { isWishlistBusy = false }

                guard let json = result as? String,
                      let data = json.data(using: .utf8),
                      let payload = try? JSONDecoder().decode(PageMeta.self, from: data)
                else {
                    showToast(AppToast(title: "Couldn’t read this page", style: .error))
                    return
                }

                let name = cleanedName(payload.title) ?? "Saved item"
                let generator = UINotificationFeedbackGenerator()
                generator.prepare()

                let result = await wishlist.toggle(
                    name: name,
                    imageURL: payload.imageURL.isEmpty ? nil : payload.imageURL,
                    productURL: payload.url,
                    price: payload.price.isEmpty ? nil : payload.price,
                    preferredProductId: WishlistItem.productSlug(from: payload.url)
                )

                if let message = result.message {
                    generator.notificationOccurred(.error)
                    showToast(AppToast(title: message, style: .error))
                    return
                }

                if result.added {
                    generator.notificationOccurred(.success)
                    showToast(
                        AppToast(
                            title: auth.isAuthenticated ? "Saved to wishlist" : "Saved on this device",
                            subtitle: name,
                            style: .success
                        )
                    )
                } else {
                    generator.notificationOccurred(.warning)
                    showToast(
                        AppToast(
                            title: "Removed from wishlist",
                            subtitle: name,
                            style: .warning
                        )
                    )
                }
            }
        }
    }

    private func cleanedName(_ raw: String?) -> String? {
        guard var value = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        if let range = value.range(of: " | ") {
            value = String(value[..<range.lowerBound])
        }
        if let range = value.range(of: " - Cuberro", options: .caseInsensitive) {
            value = String(value[..<range.lowerBound])
        }
        value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func showToast(_ newToast: AppToast) {
        toastHideTask?.cancel()
        withAnimation {
            toast = newToast
        }
        toastHideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            guard !Task.isCancelled else { return }
            withAnimation {
                if toast == newToast {
                    toast = nil
                }
            }
        }
    }
}

fileprivate struct BridgeMessage {
    let type: String
    let name: String?
    var token: String? = nil
    var user: String? = nil
}

private struct PageMeta: Decodable {
    let url: String
    let title: String
    let imageURL: String
    let price: String
}

private struct SharePayload: Identifiable {
    let id = UUID()
    let items: [Any]
}

private struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// Tells cuberro.com this page is inside the iOS app. The website skips the
/// cookie bar only when this flag is already set before its own scripts run.
fileprivate let cuberroIosAppSignalJavaScript = """
window.__CUBERRO_IOS_APP__ = true;
"""

/// App Review Guideline 5.1.2(i): the shop page shows a cookie prompt. The app
/// does not track, so the prompt must not appear inside the web view, and the
/// site must stay on essential cookies (bag, sign-in, checkout) only.
fileprivate let cuberroEssentialCookiesJavaScript = """
(function() {
  if (window.__cuberroEssentialCookies) return;
  window.__cuberroEssentialCookies = true;

  var consentKey = 'cuberro.cookie-consent';
  function essentialConsent() {
    return JSON.stringify({ analytics: false, marketing: false, at: Date.now() });
  }
  function lockConsentValue(value) {
    try {
      var parsed = JSON.parse(value);
      parsed.analytics = false;
      parsed.marketing = false;
      return JSON.stringify(parsed);
    } catch (e) {
      return essentialConsent();
    }
  }
  try {
    var originalSetItem = Storage.prototype.setItem;
    Storage.prototype.setItem = function(key, value) {
      if (this === window.localStorage && key === consentKey) value = lockConsentValue(value);
      return originalSetItem.call(this, key, value);
    };
    localStorage.setItem(consentKey, essentialConsent());
  } catch (e) {}

  var style = document.createElement('style');
  style.setAttribute('data-cuberro', 'essential-cookies');
  style.textContent = '[aria-label="Cookie consent"],[aria-label*="ookie consent"],[role="dialog"][aria-label*="ookie"]{display:none!important;visibility:hidden!important;pointer-events:none!important;}';
  (document.head || document.documentElement).appendChild(style);

  function isCookiePrompt(node) {
    if (!node || node.nodeType !== 1) return false;
    var label = node.getAttribute('aria-label') || '';
    var role = node.getAttribute('role') || '';
    if (label.toLowerCase().indexOf('cookie') !== -1) return true;
    if (role === 'dialog') {
      var text = (node.innerText || '').slice(0, 400).toLowerCase();
      return text.indexOf('cookie') !== -1;
    }
    return false;
  }

  function hidePrompt(node) {
    if (!node || !node.style) return;
    node.style.setProperty('display', 'none', 'important');
    node.style.setProperty('visibility', 'hidden', 'important');
    node.style.setProperty('pointer-events', 'none', 'important');
    node.setAttribute('aria-hidden', 'true');
  }

  function hidePrompts(root) {
    if (!root || !root.querySelectorAll) return;
    var nodes = root.querySelectorAll('[aria-label*="ookie"], [role="dialog"]');
    for (var i = 0; i < nodes.length; i++) {
      if (isCookiePrompt(nodes[i])) hidePrompt(nodes[i]);
    }
  }

  hidePrompts(document);
  var observer = new MutationObserver(function(records) {
    for (var i = 0; i < records.length; i++) {
      var added = records[i].addedNodes;
      for (var j = 0; j < added.length; j++) {
        var node = added[j];
        if (isCookiePrompt(node)) {
          hidePrompt(node);
        } else if (node.querySelectorAll) {
          hidePrompts(node);
        }
      }
    }
  });
  observer.observe(document.documentElement, { childList: true, subtree: true });
})();
"""

/// App Review Guideline 2.3.10: cuberro.com shows "Google Play" links and
/// badges (top utility bar on iPad-width layouts, footer "Download Our App"
/// block). They are irrelevant inside the iOS app, so they are removed from
/// every page rendered in the app.
fileprivate let cuberroHideThirdPartyStoresJavaScript = """
(function() {
  if (window.__cuberroHideStores) return;
  window.__cuberroHideStores = true;

  var css = [
    'a[href*="play.google.com"]',
    'a[href*="market://"]',
    '[aria-label*="Google Play" i]',
    'img[src*="google-play" i]',
    'img[alt*="Google Play" i]',
    '.footer-app-block',
    '.footer-app-badges',
    '.footer-app-qr',
    '.footer-store-badge'
  ].join(',') + '{display:none!important;}';

  function addStyle() {
    if (document.querySelector('style[data-cuberro="hide-stores"]')) return;
    var style = document.createElement('style');
    style.setAttribute('data-cuberro', 'hide-stores');
    style.textContent = css;
    (document.head || document.documentElement).appendChild(style);
  }

  function isStoreNode(el) {
    if (!el || el.nodeType !== 1) return false;
    var href = (el.getAttribute('href') || '').toLowerCase();
    if (href.indexOf('play.google.com') !== -1 || href.indexOf('market://') === 0) return true;
    var label = (el.getAttribute('aria-label') || '').toLowerCase();
    if (label.indexOf('google play') !== -1) return true;
    if (el.tagName === 'A' || el.tagName === 'BUTTON' || el.tagName === 'SPAN' || el.tagName === 'P') {
      var text = (el.textContent || '').replace(/\\s+/g, ' ').trim().toLowerCase();
      if (text === 'google play' || text === 'get it on google play' || text === 'download our app') return true;
    }
    return false;
  }

  function hideNode(el) {
    if (!el || !el.style) return;
    el.style.setProperty('display', 'none', 'important');
    el.style.setProperty('visibility', 'hidden', 'important');
    el.style.setProperty('pointer-events', 'none', 'important');
    el.setAttribute('hidden', '');
    el.setAttribute('aria-hidden', 'true');
  }

  function scrub(root) {
    if (!root || !root.querySelectorAll) return;
    var nodes = root.querySelectorAll('a, button, span, p, img, [aria-label]');
    for (var i = 0; i < nodes.length; i++) {
      var el = nodes[i];
      if (isStoreNode(el)) {
        hideNode(el);
      } else if (el.tagName === 'IMG') {
        var src = (el.getAttribute('src') || '').toLowerCase();
        if (src.indexOf('google-play') !== -1) hideNode(el);
      }
    }
    var blocks = root.querySelectorAll('.footer-app-block');
    for (var j = 0; j < blocks.length; j++) hideNode(blocks[j]);
  }

  addStyle();
  function start() {
    addStyle();
    scrub(document);
    new MutationObserver(function(records) {
      for (var i = 0; i < records.length; i++) {
        var added = records[i].addedNodes;
        for (var k = 0; k < added.length; k++) {
          var node = added[k];
          if (node.nodeType !== 1) continue;
          if (isStoreNode(node)) { hideNode(node); } else { scrub(node); }
        }
      }
    }).observe(document.documentElement, { childList: true, subtree: true });
  }
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
"""

/// Keep embedded product videos playing inline instead of hijacking the
/// screen into fullscreen when a user scrolls past them on iPhone.
fileprivate let cuberroInlineVideosJavaScript = """
(function() {
  if (window.__cuberroInlineVideos) return;
  window.__cuberroInlineVideos = true;

  function patchVideo(el) {
    if (!el || el.tagName !== 'VIDEO') return;
    el.playsInline = true;
    el.setAttribute('playsinline', '');
    el.setAttribute('webkit-playsinline', '');
  }

  function scan(root) {
    if (!root || !root.querySelectorAll) return;
    var videos = root.querySelectorAll('video');
    for (var i = 0; i < videos.length; i++) patchVideo(videos[i]);
  }

  function start() {
    scan(document);
    new MutationObserver(function(records) {
      for (var i = 0; i < records.length; i++) {
        var added = records[i].addedNodes;
        for (var j = 0; j < added.length; j++) {
          var node = added[j];
          if (node.nodeType !== 1) continue;
          if (node.tagName === 'VIDEO') { patchVideo(node); } else { scan(node); }
        }
      }
    }).observe(document.documentElement, { childList: true, subtree: true });
  }
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
"""

fileprivate let cuberroBridgeHandlerName = "cuberroBridge"

fileprivate let cuberroBridgeJavaScript = """
(function() {
  if (window.__cuberroBridgeInstalled) return;
  window.__cuberroBridgeInstalled = true;

  function productName() {
    const title = document.querySelector('meta[property="og:title"]')?.content
      || document.querySelector('h1')?.textContent
      || document.title
      || '';
    return String(title).trim();
  }

  function post(type, name) {
    try {
      window.webkit.messageHandlers.cuberroBridge.postMessage({
        type: type,
        name: name || productName()
      });
    } catch (e) {}
  }

  window.addEventListener('open-cart-sidebar', function() {
    post('cartAdded', productName());
  });

  document.addEventListener('click', function(event) {
    const button = event.target && event.target.closest
      ? event.target.closest('button, [role="button"], a')
      : null;
    if (!button) return;
    const label = (button.innerText || button.textContent || '').replace(/\\s+/g, ' ').trim().toLowerCase();
    if (label.includes('add to bag') || label === 'add') {
      setTimeout(function() {
        const after = (button.innerText || button.textContent || '').replace(/\\s+/g, ' ').trim().toLowerCase();
        if (after.includes('added') || after.includes('added to bag')) {
          post('cartAdded', productName());
        }
      }, 350);
    }
  }, true);
})();
"""

struct WebViewRepresentable: UIViewRepresentable {
    let url: URL
    @Binding var webView: WKWebView?
    @Binding var pageTitle: String
    @Binding var currentURL: URL?
    @Binding var isLoading: Bool
    @Binding var estimatedProgress: Double
    @Binding var canGoBack: Bool
    @Binding var canGoForward: Bool
    @Binding var loadFailed: Bool
    var sessionToken: String? = nil
    var sessionUser: AuthUser? = nil
    fileprivate var onBridgeMessage: (BridgeMessage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let userContent = WKUserContentController()
        userContent.add(context.coordinator, name: cuberroBridgeHandlerName)
        // Share the app's sign-in with cuberro.com before the site's scripts
        // run, so protected pages such as /account load instead of bouncing
        // to the website login.
        userContent.addUserScript(
            WKUserScript(
                source: WebSessionBridge.sessionInjectionScript(token: sessionToken, user: sessionUser),
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        userContent.addUserScript(
            WKUserScript(
                source: WebSessionBridge.sessionObserverScript(handlerName: cuberroBridgeHandlerName),
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        userContent.addUserScript(
            WKUserScript(
                source: cuberroHideThirdPartyStoresJavaScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )
        userContent.addUserScript(
            WKUserScript(
                source: cuberroIosAppSignalJavaScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        userContent.addUserScript(
            WKUserScript(
                source: cuberroEssentialCookiesJavaScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        userContent.addUserScript(
            WKUserScript(
                source: cuberroInlineVideosJavaScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )
        userContent.addUserScript(
            WKUserScript(
                source: cuberroBridgeJavaScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )

        let config = WKWebViewConfiguration()
        config.userContentController = userContent
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let view = WKWebView(frame: .zero, configuration: config)
        view.allowsBackForwardNavigationGestures = true
        view.navigationDelegate = context.coordinator
        view.uiDelegate = context.coordinator
        view.addObserver(context.coordinator, forKeyPath: #keyPath(WKWebView.estimatedProgress), options: .new, context: nil)
        context.coordinator.lastSyncedToken = sessionToken
        view.load(URLRequest(url: url))
        DispatchQueue.main.async {
            self.webView = view
            self.currentURL = url
        }
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.lastSyncedToken != sessionToken {
            context.coordinator.lastSyncedToken = sessionToken
            let script = sessionToken != nil
                ? WebSessionBridge.sessionInjectionScript(token: sessionToken, user: sessionUser)
                : WebSessionBridge.clearLocalStorageScript()
            uiView.evaluateJavaScript(script, completionHandler: nil)
        }
    }

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.removeObserver(coordinator, forKeyPath: #keyPath(WKWebView.estimatedProgress))
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: cuberroBridgeHandlerName)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        var parent: WebViewRepresentable
        var lastSyncedToken: String?

        init(_ parent: WebViewRepresentable) {
            self.parent = parent
        }

        // WebKit callbacks are nonisolated; hop to MainActor for SwiftUI bindings
        // (project uses SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor).
        nonisolated func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == cuberroBridgeHandlerName,
                  let body = message.body as? [String: Any],
                  let type = body["type"] as? String
            else { return }

            let name = body["name"] as? String
            let token = body["token"] as? String
            let user = body["user"] as? String
            Task { @MainActor in
                self.parent.onBridgeMessage(
                    BridgeMessage(type: type, name: name, token: token, user: user)
                )
            }
        }

        nonisolated override func observeValue(
            forKeyPath keyPath: String?,
            of object: Any?,
            change: [NSKeyValueChangeKey: Any]?,
            context: UnsafeMutableRawPointer?
        ) {
            guard keyPath == #keyPath(WKWebView.estimatedProgress),
                  let webView = object as? WKWebView else { return }
            let progress = webView.estimatedProgress
            Task { @MainActor in
                self.parent.estimatedProgress = progress
            }
        }

        @MainActor
        private func syncChrome(from webView: WKWebView) {
            parent.canGoBack = webView.canGoBack
            parent.canGoForward = webView.canGoForward
            parent.currentURL = webView.url
        }

        nonisolated func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            Task { @MainActor in
                self.parent.isLoading = true
                self.parent.loadFailed = false
                self.syncChrome(from: webView)
            }
        }

        nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let title = webView.title
            Task { @MainActor in
                self.parent.isLoading = false
                self.parent.loadFailed = false
                self.parent.estimatedProgress = 1
                self.syncChrome(from: webView)
                self.parent.pageTitle = title?.isEmpty == false ? (title ?? "Cuberro") : "Cuberro"
                webView.evaluateJavaScript(cuberroIosAppSignalJavaScript, completionHandler: nil)
                webView.evaluateJavaScript(cuberroEssentialCookiesJavaScript, completionHandler: nil)
                webView.evaluateJavaScript(cuberroBridgeJavaScript, completionHandler: nil)
                webView.evaluateJavaScript(cuberroHideThirdPartyStoresJavaScript, completionHandler: nil)
                webView.evaluateJavaScript(cuberroInlineVideosJavaScript, completionHandler: nil)
                if let token = self.parent.sessionToken, !token.isEmpty {
                    webView.evaluateJavaScript(
                        WebSessionBridge.sessionInjectionScript(token: token, user: self.parent.sessionUser),
                        completionHandler: nil
                    )
                }
            }
        }

        nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleFailure(webView: webView, error: error)
        }

        nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleFailure(webView: webView, error: error)
        }

        /// Keep `target=_blank` / window.open links inside the same web view.
        nonisolated func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }

        nonisolated func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            let scheme = url.scheme?.lowercased() ?? ""
            let host = url.host?.lowercased() ?? ""
            // Guideline 2.3.10: never send iOS users to Google Play.
            if scheme == "market" || host == "play.google.com" || host.hasSuffix(".play.google.com") {
                decisionHandler(.cancel)
                return
            }

            if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "blob" {
                decisionHandler(.allow)
                return
            }

            // tel:, mailto:, etc.
            Task { @MainActor in
                #if os(iOS)
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                #endif
            }
            decisionHandler(.cancel)
        }

        nonisolated private func handleFailure(webView: WKWebView, error: Error) {
            let nsError = error as NSError
            let cancelled = nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled
            Task { @MainActor in
                self.parent.isLoading = false
                self.syncChrome(from: webView)
                if cancelled { return }
                self.parent.loadFailed = true
            }
        }
    }
}
