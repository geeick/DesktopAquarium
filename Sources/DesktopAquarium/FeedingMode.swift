import AppKit
import Carbon

// Carbon hotkeys register only the two requested shortcuts, without monitoring
// arbitrary keyboard input or requiring an Accessibility event tap.
@MainActor
final class FeedingHotKeys {
    private var handler: EventHandlerRef?
    private var toggle: EventHotKeyRef?
    private var escape: EventHotKeyRef?
    private let action: (UInt32) -> Void
    private static let signature: OSType = 0x44514151 // DQAQ

    init(action: @escaping (UInt32) -> Void) {
        self.action = action
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event = event, let context = context else { return OSStatus(eventNotHandledErr) }
            var key = EventHotKeyID()
            let result = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                           EventParamType(typeEventHotKeyID), nil,
                                           MemoryLayout<EventHotKeyID>.size, nil, &key)
            guard result == noErr, key.signature == 0x44514151 else { return OSStatus(eventNotHandledErr) }
            let owner = Unmanaged<FeedingHotKeys>.fromOpaque(context).takeUnretainedValue()
            let id = key.id
            Task { @MainActor in owner.action(id) }
            return noErr
        }, 1, &type, context, &handler)
        if status != noErr { handler = nil }
    }

    func registerToggle() -> Bool {
        guard handler != nil else { return false }
        if toggle != nil { return true }
        let id = EventHotKeyID(signature: Self.signature, id: 1)
        return RegisterEventHotKey(UInt32(kVK_ANSI_F), UInt32(optionKey), id,
                                   GetApplicationEventTarget(), 0, &toggle) == noErr
    }

    func registerEscape() -> Bool {
        guard handler != nil else { return false }
        if escape != nil { return true }
        let id = EventHotKeyID(signature: Self.signature, id: 2)
        return RegisterEventHotKey(UInt32(kVK_Escape), 0, id,
                                   GetApplicationEventTarget(), 0, &escape) == noErr
    }

    func unregisterEscape() {
        if let escape = escape { UnregisterEventHotKey(escape) }
        escape = nil
    }

    deinit {
        if let escape = escape { UnregisterEventHotKey(escape) }
        if let toggle = toggle { UnregisterEventHotKey(toggle) }
        if let handler = handler { RemoveEventHandler(handler) }
    }
}

final class FeedingOverlay: NSView {
    var planting = false
    var onClick: ((CGPoint, Int) -> Void)?
    var onExit: (() -> Void)?
    override var isOpaque: Bool { false }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        // A faint nonzero alpha surface ensures the window receives mouse hits.
        NSColor.black.withAlphaComponent(0.035).setFill()
        NSBezierPath(rect: bounds).fill()
        let text = planting ? "Planting mode  •  Click to plant along the bottom below your cursor  •  Esc to exit" : "Feeding mode  •  Click to feed fish or fertilize plants  •  Double-click to scatter  •  Esc / ⌥F to exit"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .medium),
            .foregroundColor: NSColor.white
        ]
        let label = NSAttributedString(string: text, attributes: attributes)
        let size = label.size()
        let rect = CGRect(x: (bounds.width - size.width) / 2 - 12,
                          y: bounds.height - size.height - 26,
                          width: size.width + 24, height: size.height + 12)
        NSColor.black.withAlphaComponent(0.75).setFill()
        NSBezierPath(roundedRect: rect, xRadius: 9, yRadius: 9).fill()
        label.draw(at: CGPoint(x: rect.minX + 12, y: rect.minY + 6))
    }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
    override func mouseDown(with event: NSEvent) {
        guard let window = window else { return }
        onClick?(window.convertPoint(toScreen: event.locationInWindow), event.clickCount)
    }
    // Consume the matching release and drag; do not forward them to the desktop.
    override func mouseUp(with event: NSEvent) {}
    override func mouseDragged(with event: NSEvent) {}
    override func rightMouseDown(with event: NSEvent) {}
    override func rightMouseUp(with event: NSEvent) {}
    override func rightMouseDragged(with event: NSEvent) {}
    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) { onExit?() }
        else { super.keyDown(with: event) }
    }
}
