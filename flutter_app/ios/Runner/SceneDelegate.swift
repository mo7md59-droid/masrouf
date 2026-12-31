import Flutter
import UIKit

/// Handles `masrouf://add?sms=...` deep links from iPhone Shortcuts Automation.
class SceneDelegate: FlutterSceneDelegate {
  private let channelName = "com.masrouf.tracker/sms"
  private var pendingSms: String?
  private var channel: FlutterMethodChannel?

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)

    if let url = connectionOptions.urlContexts.first?.url {
      pendingSms = extractSms(from: url)
    }

    if let windowScene = scene as? UIWindowScene,
       let controller = windowScene.windows.first?.rootViewController as? FlutterViewController {
      let methodChannel = FlutterMethodChannel(
        name: channelName,
        binaryMessenger: controller.binaryMessenger
      )
      methodChannel.setMethodCallHandler { [weak self] call, result in
        if call.method == "getInitialSharedSms" {
          let sms = self?.pendingSms
          self?.pendingSms = nil
          result(sms)
        } else if call.method == "hasSmsPermission" || call.method == "requestSmsPermission" {
          result(false)
        } else if call.method == "readRecentSms" {
          result([])
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      channel = methodChannel
    }
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    guard let url = URLContexts.first?.url, let sms = extractSms(from: url) else {
      super.scene(scene, openURLContexts: URLContexts)
      return
    }
    if let channel = channel {
      channel.invokeMethod(
        "onIncomingSms",
        arguments: [
          "sender": "iOS Shortcut",
          "body": sms,
          "date": Int(Date().timeIntervalSince1970 * 1000)
        ]
      )
    } else {
      pendingSms = sms
    }
  }

  private func extractSms(from url: URL) -> String? {
    guard url.scheme == "masrouf", url.host == "add",
          let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
      return nil
    }
    return components.queryItems?.first(where: { $0.name == "sms" })?.value
  }
}
