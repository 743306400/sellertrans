import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private var returnFocusAfterShow = false

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)

    NotificationCenter.default.addObserver(
      forName: NSNotification.Name("sellertrans.returnFocusAfterShow"),
      object: nil,
      queue: .main) { [weak self] _ in
        self?.returnFocusAfterShow = true
      }
  }

  override func applicationDidBecomeActive(_ notification: Notification) {
    super.applicationDidBecomeActive(notification)

    if returnFocusAfterShow {
      returnFocusAfterShow = false
      // hide + unhide: 窗口保持可见，但焦点返回上一个应用
      DispatchQueue.main.async {
        NSApp.hide(nil)
        NSApp.unhide(nil)
      }
    }
  }
}
