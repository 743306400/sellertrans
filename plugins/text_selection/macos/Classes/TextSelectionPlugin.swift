import Cocoa
import FlutterMacOS

public class TextSelectionPlugin: NSObject, FlutterPlugin {
    private var eventSink: FlutterEventSink?
    private var isListening = false
    private var lastSelection: String = ""
    private var monitor: Any?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "sellertrans/text_selection",
            binaryMessenger: registrar.messenger)
        let eventChannel = FlutterEventChannel(
            name: "sellertrans/text_selection/events",
            binaryMessenger: registrar.messenger)
        let instance = TextSelectionPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
        eventChannel.setStreamHandler(instance)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "startListening":
            startListening()
            result(true)
        case "stopListening":
            stopListening()
            result(true)
        case "getSelectedText":
            result(getSelectedText())
        case "hasAccessibilityPermission":
            result(hasAccessibilityPermission())
        case "requestAccessibilityPermission":
            requestAccessibilityPermission()
            result(true)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Accessibility Permission

    private func hasAccessibilityPermission() -> Bool {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as NSString: false]
        return AXIsProcessTrustedWithOptions(options)
    }

    private func requestAccessibilityPermission() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as NSString: true]
        _ = AXIsProcessTrustedWithOptions(options)
    }

    // MARK: - Listening

    private func startListening() {
        guard !isListening else { return }
        isListening = true

        // 先请求辅助功能权限
        if !hasAccessibilityPermission() {
            requestAccessibilityPermission()
            // 权限弹窗会阻塞，在主线程稍后重试
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.doStartListening()
            }
            return
        }

        doStartListening()
    }

    private func doStartListening() {
        // 全局鼠标事件监听: 鼠标松开时检查选中文字
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp, .keyUp]) { [weak self] event in
            self?.handleSelectionEvent(event)
        }
    }

    private func stopListening() {
        isListening = false
        if let m = monitor {
            NSEvent.removeMonitor(m)
            monitor = nil
        }
    }

    private func handleSelectionEvent(_ event: NSEvent) {
        // 鼠标松开或键盘操作后，延迟 200ms 等待选中完成
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self = self, self.isListening else { return }
            guard let text = self.getSelectedText(), !text.isEmpty else { return }

            // 去重: 相同文本不重复推送
            if text == self.lastSelection { return }
            self.lastSelection = text

            // 推送到 Flutter
            self.eventSink?(text)
        }
    }

    // MARK: - AX API

    private func getSelectedText() -> String? {
        // 获取当前聚焦的应用
        let systemElement = AXUIElementCreateSystemWide()
        var focusedApp: CFTypeRef?
        let appResult = AXUIElementCopyAttributeValue(
            systemElement,
            kAXFocusedApplicationAttribute as CFString,
            &focusedApp)

        guard appResult == .success, let app = focusedApp else { return nil }

        // 获取焦点元素
        var focusedElement: CFTypeRef?
        let focusResult = AXUIElementCopyAttributeValue(
            app as! AXUIElement,
            kAXFocusedUIElementAttribute as CFString,
            &focusedElement)

        guard focusResult == .success, let element = focusedElement else { return nil }

        // 获取选中的文字
        var selectedText: CFTypeRef?
        let textResult = AXUIElementCopyAttributeValue(
            element as! AXUIElement,
            kAXSelectedTextAttribute as CFString,
            &selectedText)

        guard textResult == .success, let text = selectedText as? String else { return nil }

        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - FlutterStreamHandler

extension TextSelectionPlugin: FlutterStreamHandler {
    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        stopListening()
        return nil
    }
}
