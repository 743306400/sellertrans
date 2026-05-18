import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private var previousAppPID: pid_t = -1

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)

    if let window = mainFlutterWindow {
      window.styleMask.insert(.nonactivatingPanel)
      window.level = .floating
      window.collectionBehavior = [.canJoinAllSpaces]
    }
  }

  @objc func savePreviousApp(_ pidNumber: NSNumber) {
    previousAppPID = pidNumber.int32Value
  }

  override func applicationDidBecomeActive(_ notification: Notification) {
    super.applicationDidBecomeActive(notification)
    guard previousAppPID > 0 else { return }
    let previousApp = NSRunningApplication(processIdentifier: previousAppPID)
    previousApp?.activate(options: .activateIgnoringOtherApps)
    previousAppPID = -1
  }
}
