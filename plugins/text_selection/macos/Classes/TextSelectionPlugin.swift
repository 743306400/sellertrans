import Cocoa
import FlutterMacOS

public class TextSelectionPlugin: NSObject, FlutterPlugin {
    private var eventSink: FlutterEventSink?
    private var isListening = false
    private var lastSelection: String = ""
    private var monitor: Any?
    private var pollTimer: Timer?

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
        case "preparePopupShow":
            let frontApp = NSWorkspace.shared.frontmostApplication
            let pid = frontApp?.processIdentifier ?? -1
            NSApp.delegate?.perform(NSSelectorFromString("savePreviousApp:"), with: NSNumber(value: pid))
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

        if !hasAccessibilityPermission() {
            requestAccessibilityPermission()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.doStartListening()
            }
            return
        }

        doStartListening()
    }

    private func doStartListening() {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp, .keyUp]) { [weak self] event in
            self?.handleSelectionEvent(event)
        }

        pollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.pollCheck()
        }
    }

    private func stopListening() {
        isListening = false
        if let m = monitor {
            NSEvent.removeMonitor(m)
            monitor = nil
        }
        pollTimer?.invalidate()
        pollTimer = nil
    }

    private func handleSelectionEvent(_ event: NSEvent) {
        let isMouseUp = event.type == .leftMouseUp
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self = self, self.isListening else { return }
            self.checkAndPush(tryCopy: isMouseUp, shouldPush: isMouseUp)
        }
    }

    private func pollCheck() {
        guard isListening else { return }
        checkAndPush(tryCopy: false, shouldPush: false)
    }

    private func checkAndPush(tryCopy: Bool = false, shouldPush: Bool = false) {
        var selectedText: String?

        if let text = getSelectedText(), !text.isEmpty {
            selectedText = text
        } else if tryCopy {
            guard canUseSimulateCopy() else { return }
            selectedText = simulateCopyAndGetText()
        }

        guard let text = selectedText, !text.isEmpty else { return }

        if shouldPush {
            if text == lastSelection { return }
            lastSelection = text
            eventSink?(text)
        }
    }

    // MARK: - Cmd+C Fallback

    /// Cmd+C 兜底是否可用：仅浏览器/WebView 应用（AX API 对这类应用失效）
    private func canUseSimulateCopy() -> Bool {
        let allowedIds: Set<String> = [
            "com.apple.Safari",
            "com.google.Chrome",
            "com.microsoft.edgemac",
            "org.mozilla.firefox",
            "com.operasoftware.Opera",
            "com.brave.Browser",
            "com.vivaldi.Vivaldi",
            "com.tencent.xinWeChat",
        ]

        guard let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier else {
            return false
        }
        return allowedIds.contains(id)
    }

    private func simulateCopyAndGetText() -> String? {
        let pasteboard = NSPasteboard.general
        let oldChangeCount = pasteboard.changeCount
        let oldString = pasteboard.string(forType: .string)

        let src = CGEventSource(stateID: .hidSystemState)
        let keyDown = CGEvent(keyboardEventSource: src, virtualKey: 0x08, keyDown: true)
        keyDown?.flags = .maskCommand
        let keyUp = CGEvent(keyboardEventSource: src, virtualKey: 0x08, keyDown: false)
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)

        Thread.sleep(forTimeInterval: 0.05)

        guard pasteboard.changeCount != oldChangeCount else {
            return nil
        }

        let newText = pasteboard.string(forType: .string)

        pasteboard.clearContents()
        if let old = oldString {
            pasteboard.setString(old, forType: .string)
        }

        return newText?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - AX API

    private func getSelectedText() -> String? {
        let systemElement = AXUIElementCreateSystemWide()

        var focusedApp: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            systemElement,
            kAXFocusedApplicationAttribute as CFString,
            &focusedApp) == .success,
            let app = focusedApp else {
            return nil
        }

        let appElement = app as! AXUIElement

        if let text = getSelectedTextDirect(appElement) {
            return text
        }
        if let text = getSelectedTextViaRange(appElement) {
            return text
        }
        if let text = getSelectedTextViaMarkerRange(appElement) {
            return text
        }

        var focusedElement: CFTypeRef?
        let focusResult = AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedUIElementAttribute as CFString,
            &focusedElement)
        guard focusResult == .success, let element = focusedElement else {
            return nil
        }

        let axElement = element as! AXUIElement

        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(axElement, kAXRoleAttribute as CFString, &role)
        let roleStr = role as? String ?? ""

        if let text = getSelectedTextDirect(axElement) {
            return text
        }

        if let text = getSelectedTextViaRange(axElement) {
            return text
        }

        if let text = getSelectedTextViaMarkerRange(axElement) {
            return text
        }

        if roleStr == "AXGroup" {
            return nil
        }

        if let text = getSelectedTextRecursive(axElement) {
            return text
        }

        if let text = getSelectedTextRecursive(appElement) {
            return text
        }

        return nil
    }

    private func getSelectedTextDirect(_ element: AXUIElement) -> String? {
        var selectedText: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextAttribute as CFString,
            &selectedText) == .success,
            let text = selectedText as? String,
            !text.isEmpty else { return nil }

        // 排除纯光标（无选中范围）：如 Android Studio 单击不放文字但 AX 返回整行
        var rangeValue: CFTypeRef?
        if AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextRangeAttribute as CFString,
            &rangeValue) == .success,
            let axValue = rangeValue {
            var cfRange = CFRange(location: 0, length: 0)
            if AXValueGetValue(axValue as! AXValue, .cfRange, &cfRange), cfRange.length == 0 {
                return nil
            }
        }

        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func getSelectedTextViaRange(_ element: AXUIElement) -> String? {
        var range: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextRangeAttribute as CFString,
            &range) == .success,
            range != nil else { return nil }

        var text: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(
            element,
            kAXStringForRangeParameterizedAttribute as CFString,
            range!,
            &text) == .success,
            let str = text as? String,
            !str.isEmpty else { return nil }
        return str.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func getSelectedTextViaMarkerRange(_ element: AXUIElement) -> String? {
        var markerRange: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextMarkerRangeAttribute as CFString,
            &markerRange) == .success,
            markerRange != nil else { return nil }

        var text: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(
            element,
            kAXStringForRangeParameterizedAttribute as CFString,
            markerRange!,
            &text) == .success,
            let str = text as? String,
            !str.isEmpty else { return nil }
        return str.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func getSelectedTextRecursive(_ element: AXUIElement, depth: Int = 0) -> String? {
        guard depth < 20 else { return nil }

        if let text = getSelectedTextDirect(element)
            ?? getSelectedTextViaRange(element)
            ?? getSelectedTextViaMarkerRange(element) {
            return text
        }

        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            element,
            kAXChildrenAttribute as CFString,
            &children) == .success,
            let childrenArray = children as? [AXUIElement] else {
            return nil
        }

        for child in childrenArray {
            if let text = getSelectedTextRecursive(child, depth: depth + 1) {
                return text
            }
        }

        return nil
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
