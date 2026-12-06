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
    let infoChannel = FlutterMethodChannel(name: "com.poso.pixivo/app_info", binaryMessenger: registrar.messenger())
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
