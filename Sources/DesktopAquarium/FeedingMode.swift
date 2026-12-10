import AppKit
import Carbon

// Carbon hotkeys register only the two requested shortcuts, without monitoring
// arbitrary keyboard input or requiring an Accessibility event tap.
@MainActor
final class FeedingHotKeys {
    private var handler: EventHandlerRef?
    private var toggle: EventHotKeyRef?
    private var escape: EventHotKeyRef?
    private var plant: EventHotKeyRef?
    private var choices: [EventHotKeyRef] = []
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

    func registerPlant() {
        guard handler != nil, plant == nil else { return }
        let id = EventHotKeyID(signature: Self.signature, id: 3)
        RegisterEventHotKey(UInt32(kVK_ANSI_P), UInt32(optionKey), id, GetApplicationEventTarget(), 0, &plant)
    }
    func registerChoices() {
        unregisterChoices()
        let keys = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6]
        for (i, code) in keys.enumerated() {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: Self.signature, id: UInt32(10 + i))
            if RegisterEventHotKey(UInt32(code), 0, id, GetApplicationEventTarget(), 0, &ref) == noErr, let ref = ref { choices.append(ref) }
        }
    }
    func unregisterChoices() {
        for ref in choices { UnregisterEventHotKey(ref) }
        choices.removeAll()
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
        if let plant = plant { UnregisterEventHotKey(plant) }
        for ref in choices { UnregisterEventHotKey(ref) }
        if let handler = handler { RemoveEventHandler(handler) }
    }
}

final class FeedingOverlay: NSView {
    var planting = false
    var selection = 0
    var onSelect: ((Int) -> Void)?
    var plantStatus = ""
    private let choices = ["1 Feed", "2 Kelp", "3 Glow", "4 Purple coral", "5 Pink coral", "6 Remove"]
    private func toolRect(_ i: Int) -> CGRect {
        let width = min(112, (bounds.width - 20) / 6)
        return CGRect(x: (bounds.width - width * 6) / 2 + CGFloat(i) * width, y: bounds.height - 78, width: width - 2, height: 30)
    }
    var onClick: ((CGPoint, Int) -> Void)?
    var onExit: (() -> Void)?
    override var isOpaque: Bool { false }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        // A faint nonzero alpha surface ensures the window receives mouse hits.
        NSColor.black.withAlphaComponent(0.035).setFill()
        NSBezierPath(rect: bounds).fill()
        let text = selection == 5 ? "Click a plant to remove it • Esc to exit" : planting ? "Click to plant • Esc to exit" : "Click to feed • Double-click to scatter • Esc to exit"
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
        let status = NSAttributedString(string: plantStatus, attributes: attributes)
        let statusSize = status.size()
        let statusRect = CGRect(x: (bounds.width - statusSize.width) / 2 - 8, y: bounds.height - 109, width: statusSize.width + 16, height: 22)
        NSColor.black.withAlphaComponent(0.75).setFill()
        NSBezierPath(roundedRect: statusRect, xRadius: 6, yRadius: 6).fill()
        status.draw(at: CGPoint(x: statusRect.minX + 8, y: statusRect.midY - statusSize.height / 2))
        for i in choices.indices {
            let r = toolRect(i)
            (selection == i ? NSColor.systemTeal.withAlphaComponent(0.9) : NSColor.black.withAlphaComponent(0.8)).setFill()
            NSBezierPath(roundedRect: r, xRadius: 6, yRadius: 6).fill()
            let title = NSAttributedString(string: choices[i], attributes: attributes)
            title.draw(at: CGPoint(x: r.midX - title.size().width / 2, y: r.midY - title.size().height / 2))
        }
    }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
    override func mouseDown(with event: NSEvent) {
        guard let window = window else { return }
        let local = convert(event.locationInWindow, from: nil)
        if let i = choices.indices.first(where: { toolRect($0).contains(local) }) { onSelect?(i); return }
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
