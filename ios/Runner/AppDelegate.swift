import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PixivoStorage") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "com.poso.pixivo/storage",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "availableBytes" else {
        result(FlutterMethodNotImplemented)
        return
      }
      do {
        let directory = try FileManager.default.url(
          for: .applicationSupportDirectory,
          in: .userDomainMask,
          appropriateFor: nil,
          create: true
        )
        let values = try directory.resourceValues(
          forKeys: [.volumeAvailableCapacityForImportantUsageKey]
        )
        result(values.volumeAvailableCapacityForImportantUsage)
      } catch {
        result(FlutterError(
          code: "storage_unavailable",
          message: "Storage information unavailable",
          details: nil
        ))
      }
    }
    let albumSettingsChannel = FlutterMethodChannel(name: "com.poso.pixivo/album_settings", binaryMessenger: registrar.messenger())
    albumSettingsChannel.setMethodCallHandler { call, result in
      guard call.method == "open" else { result(FlutterMethodNotImplemented); return }
      guard let url = URL(string: UIApplication.openSettingsURLString) else { result(false); return }
      UIApplication.shared.open(url, options: [:]) { opened in result(opened) }
    }
    let infoChannel = FlutterMethodChannel(name: "com.poso.pixivo/app_info", binaryMessenger: registrar.messenger())
    let privacyChannel = FlutterMethodChannel(name: "com.poso.pixivo/privacy", binaryMessenger: registrar.messenger())
    privacyChannel.setMethodCallHandler { call, result in
      guard call.method == "setEnabled" else { result(FlutterMethodNotImplemented); return }
      guard let enabled = call.arguments as? Bool else {
        result(FlutterError(code: "invalid_argument", message: "Expected a boolean", details: nil)); return
      }
      SceneDelegate.privacyEnabled = enabled
      for scene in UIApplication.shared.connectedScenes {
        (scene.delegate as? SceneDelegate)?.updatePrivacyCover(scene)
      }
      result(nil)
    }
    infoChannel.setMethodCallHandler { call, result in
      guard call.method == "version" else { result(FlutterMethodNotImplemented); return }
      guard let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
            let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String else {
        result(FlutterError(code: "version_unavailable", message: "Version unavailable", details: nil)); return
      }
      result(["version": version, "build": build])
    }
  }
}
