import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    excludeDocumentsFromBackup()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// Parlo speichert nur auf dem Gerät. Die Datenbank liegt im
  /// Documents-Ordner, den iOS sonst ins iCloud-Backup (und beim Umzug auf
  /// ein neues iPhone) mitnimmt. Das Merkmal am Ordner gilt auch für alles
  /// darin, auch für später angelegte Dateien. Bei jedem Start setzen,
  /// falls es verloren ging (z. B. nach einer Wiederherstellung).
  private func excludeDocumentsFromBackup() {
    guard
      var url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
    else { return }
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    // Scheitert es, startet die App trotzdem; dann bleibt es beim Backup.
    try? url.setResourceValues(values)
  }
}
