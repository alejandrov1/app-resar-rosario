import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Permite mostrar los recordatorios aunque la app esté abierta.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private var canalRespaldo: FlutterMethodChannel?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Las voces naturales se pueden volver a descargar: Apple pide que no entren al respaldo de iCloud.
    if let registrador = engineBridge.pluginRegistry.registrar(forPlugin: "RespaldoSantoRosario") {
      let canal = FlutterMethodChannel(name: "santo_rosario/respaldo", binaryMessenger: registrador.messenger())
      canal.setMethodCallHandler { llamada, resultado in
        guard llamada.method == "excluirDelRespaldo",
              let ruta = (llamada.arguments as? [String: Any])?["ruta"] as? String else {
          resultado(FlutterMethodNotImplemented)
          return
        }
        var url = URL(fileURLWithPath: ruta, isDirectory: true)
        var valores = URLResourceValues()
        valores.isExcludedFromBackup = true
        do {
          try url.setResourceValues(valores)
          resultado(nil)
        } catch {
          resultado(FlutterError(code: "respaldo", message: error.localizedDescription, details: nil))
        }
      }
      canalRespaldo = canal
    }
  }
}
