//
//  WebSessionBridge.swift
//  cuberro
//
//  App Review Guideline 2.1(a): "My account" on cuberro.com is a protected
//  route. The website keeps its sign-in in localStorage under
//  `cubero.client.auth` (spelling matches the site bundle). The app signs in
//  natively, so without this bridge every web view opened as a guest and
//  /account bounced to the login screen instead of showing account content.
//

import Foundation
import WebKit

enum WebSessionBridge {
    /// localStorage key used by the cuberro.com storefront for the JWT session.
    static let storageKey = "cubero.client.auth"

    /// Script injected at document start so the website boots already signed
    /// in with the same session the app holds. Only runs on cuberro.com.
    static func sessionInjectionScript(token: String?, user: AuthUser?) -> String {
        guard let token, !token.isEmpty else {
            return "/* cuberro: no app session */"
        }

        var userObject: [String: String] = [:]
        if let id = user?.id { userObject["_id"] = id; userObject["id"] = id }
        if let name = user?.name { userObject["name"] = name }
        if let email = user?.email { userObject["email"] = email }
        if let phone = user?.phone { userObject["phone"] = phone }

        let payload: [String: Any] = [
            "token": token,
            "user": userObject.isEmpty ? NSNull() : userObject,
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8),
              let keyData = try? JSONSerialization.data(withJSONObject: [storageKey]),
              let keyArray = String(data: keyData, encoding: .utf8)
        else {
            return "/* cuberro: session encode failed */"
        }

        return """
        (function() {
          try {
            var host = (location.hostname || '').toLowerCase();
            if (host !== 'cuberro.com' && !host.endsWith('.cuberro.com')) return;
            var key = \(keyArray)[0];
            var appSession = \(json);
            var existing = null;
            try { existing = JSON.parse(localStorage.getItem(key) || 'null'); } catch (e) {}
            if (!existing || existing.token !== appSession.token) {
              localStorage.setItem(key, JSON.stringify(appSession));
            }
            window.__CUBERRO_APP_TOKEN__ = appSession.token;
          } catch (e) {}
        })();
        """
    }

    /// Removes the website's stored session from localStorage on a live web view
    /// when the user signs out natively in the app.
    static func clearLocalStorageScript() -> String {
        """
        (function() {
          try {
            var host = (location.hostname || '').toLowerCase();
            if (host !== 'cuberro.com' && !host.endsWith('.cuberro.com')) return;
            window.__CUBERRO_APP_TOKEN__ = null;
            localStorage.removeItem('\(storageKey)');
          } catch (e) {}
        })();
        """
    }

    /// Reports website sign-in / sign-out back to the app so both stay in sync.
    static func sessionObserverScript(handlerName: String) -> String {
        """
        (function() {
          if (window.__cuberroSessionObserver) return;
          window.__cuberroSessionObserver = true;
          var key = '\(storageKey)';
          function post(type, token, user) {
            try {
              window.webkit.messageHandlers.\(handlerName).postMessage({
                type: type,
                token: token || '',
                user: user ? JSON.stringify(user) : ''
              });
            } catch (e) {}
          }
          try {
            var originalSet = Storage.prototype.setItem;
            var originalRemove = Storage.prototype.removeItem;
            Storage.prototype.setItem = function(k, v) {
              var result = originalSet.call(this, k, v);
              if (this === window.localStorage && k === key) {
                try {
                  var parsed = JSON.parse(v);
                  if (parsed && parsed.token && parsed.token !== window.__CUBERRO_APP_TOKEN__) {
                    window.__CUBERRO_APP_TOKEN__ = parsed.token;
                    post('authSession', parsed.token, parsed.user);
                  }
                } catch (e) {}
              }
              return result;
            };
            Storage.prototype.removeItem = function(k) {
              var result = originalRemove.call(this, k);
              if (this === window.localStorage && k === key && window.__CUBERRO_APP_TOKEN__) {
                window.__CUBERRO_APP_TOKEN__ = null;
                post('authCleared');
              }
              return result;
            };
          } catch (e) {}
          // Website already signed in (e.g. on an earlier visit) but the app is not.
          try {
            if (!window.__CUBERRO_APP_TOKEN__) {
              var stored = JSON.parse(localStorage.getItem(key) || 'null');
              if (stored && stored.token) {
                window.__CUBERRO_APP_TOKEN__ = stored.token;
                post('authSession', stored.token, stored.user);
              }
            }
          } catch (e) {}
        })();
        """
    }

    /// Clears the website's stored session (localStorage / cookies) so signing
    /// out in the app also signs out every web view.
    @MainActor
    static func clearWebsiteSession() async {
        let store = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await store.dataRecords(ofTypes: types)
        let cuberro = records.filter { $0.displayName.lowercased().contains("cuberro") }
        guard !cuberro.isEmpty else { return }
        await store.removeData(ofTypes: types, for: cuberro)
    }
}
