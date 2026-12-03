import AppKit
import ImageIO
import QuartzCore
import CoreText

@MainActor
final class Artwork {
    static let shared = Artwork()
    private var images: [String: CGImage] = [:]
    private let directory: URL

    private init() {
        let bundled = Bundle.main.resourceURL?.appendingPathComponent("Assets", isDirectory: true)
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Assets", isDirectory: true)
        directory = bundled.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil } ?? source
        let font = directory.appendingPathComponent("zcool-kuaile.ttf")
        CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
    }

    func image(_ name: String) -> CGImage? {
        if let cached = images[name] { return cached }
        guard let source = CGImageSourceCreateWithURL(directory.appendingPathComponent(name + ".png") as CFURL, nil),
            let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: 512,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
            ] as CFDictionary) else { return nil }
        images[name] = image
        return image
    }

    func discardCachedImages() { images.removeAll(keepingCapacity: true) }
}

@MainActor
final class FanView: NSView {
    private let rotor = CALayer()
    private let housing = CALayer()
    private let face = CALayer()
    private var tracking: NSTrackingArea?
    private var currentMood = ""
    private var currentSkin: FanSkin?
    private var rotationDuration = 0.0
    private var savedAngle = 0.0
    private var cpu = 0.0
    private var animate = true
    private var dragOrigin: (pointer: NSPoint, window: NSPoint)?
    private var didDrag = false
    var onHover: ((Bool) -> Void)?
    var onClick: (() -> Void)?
    var onDragStart: (() -> Void)?
    var onDragEnd: (() -> Void)?
    var contextMenuProvider: (() -> NSMenu)?

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override var needsPanelToBecomeKey: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.isGeometryFlipped = true
        for item in [rotor, housing, face] {
            item.contentsGravity = .resizeAspect
            item.contentsScale = 2
            layer?.addSublayer(item)
        }
        face.contentsRect = CGRect(x: 0.08, y: 0.08, width: 0.84, height: 0.84)
        face.masksToBounds = true
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("奶油风扇精灵，点击固定资源面板")
        toolTip = "悬停查看资源 · 点击固定面板 · 拖动移动 · 右键更多操作"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is unsupported") }

    override func layout() {
        super.layout()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let skin = currentSkin ?? .cream
        housing.frame = bounds
        let center = CGPoint(x: bounds.width * skin.center.x, y: bounds.height * skin.center.y)
        rotor.bounds = CGRect(x: 0, y: 0, width: bounds.width * skin.rotorSize, height: bounds.height * skin.rotorSize)
        rotor.position = center
        face.bounds = CGRect(x: 0, y: 0, width: bounds.width * skin.faceSize, height: bounds.height * skin.faceSize)
        face.position = center
        face.cornerRadius = skin.isPixel || skin == .felt ? 0 : face.bounds.width / 2
        CATransaction.commit()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect], owner: self)
        addTrackingArea(area); tracking = area
    }
    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        // Use the event's original position: a queued synthetic/coalesced event
        // can be delivered after the live cursor has already reached its end.
        dragOrigin = (window.convertPoint(toScreen: event.locationInWindow), window.frame.origin)
        didDrag = false
    }
    override func mouseDragged(with event: NSEvent) {
        guard let origin = dragOrigin, let window else { return }
        let pointer = NSEvent.mouseLocation
        let dx = pointer.x - origin.pointer.x
        let dy = pointer.y - origin.pointer.y
        guard didDrag || hypot(dx, dy) >= 3 else { return }
        if !didDrag { didDrag = true; onDragStart?() }
        window.setFrameOrigin(NSPoint(x: origin.window.x + dx, y: origin.window.y + dy))
    }
    override func mouseUp(with event: NSEvent) {
        guard let origin = dragOrigin else { return }
        // Finish a coalesced drag even if AppKit delivered no intermediate
        // mouseDragged event. A normal click remains inside the 3pt threshold.
        if !didDrag, let window {
            let end = window.convertPoint(toScreen: event.locationInWindow)
            let dx = end.x - origin.pointer.x
            let dy = end.y - origin.pointer.y
            if hypot(dx, dy) >= 3 {
                didDrag = true
                onDragStart?()
                window.setFrameOrigin(NSPoint(x: origin.window.x + dx, y: origin.window.y + dy))
            }
        }
        dragOrigin = nil
        if didDrag { onDragEnd?() } else { onClick?() }
    }
    override func rightMouseDown(with event: NSEvent) {
        if let menu = contextMenuProvider?() { NSMenu.popUpContextMenu(menu, with: event, for: self) }
    }
    override func accessibilityPerformPress() -> Bool {
        onClick?(); return true
    }

    func update(cpu: Double, animate: Bool, skin: FanSkin) {
        self.cpu = min(100, max(0, cpu))
        self.animate = animate
        if currentSkin != skin {
            // Keep decoded artwork bounded to the current skin, even after
            // repeatedly visiting all four appearances.
            Artwork.shared.discardCachedImages()
            currentSkin = skin
            currentMood = ""
            CATransaction.begin(); CATransaction.setDisableActions(true)
            rotor.contents = Artwork.shared.image(skin.asset("fan-rotor"))
            housing.contents = Artwork.shared.image(skin.asset("fan-housing"))
            rotor.anchorPoint = skin.rotorAnchor
            // The plush skin includes a wool-lined rear well. Its blades sit
            // above that fabric; other skins have a transparent front grille.
            housing.zPosition = skin == .felt ? 0 : 1
            rotor.zPosition = skin == .felt ? 1 : 0
            face.zPosition = 2
            // Preserve the new face's wispy alpha edge instead of cutting its
            // wool fibers into a mathematically perfect circle.
            face.contentsRect = skin == .felt ? CGRect(x: 0, y: 0, width: 1, height: 1)
                : CGRect(x: 0.08, y: 0.08, width: 0.84, height: 0.84)
            face.masksToBounds = skin != .felt
            face.anchorPoint = skin == .felt ? CGPoint(x: 0.4908, y: 0.4940) : CGPoint(x: 0.5, y: 0.5)
            for item in [rotor, housing, face] {
                item.magnificationFilter = skin.isPixel ? .nearest : .linear
                item.minificationFilter = skin.isPixel ? .nearest : .linear
            }
            CATransaction.commit()
            needsLayout = true
            layoutSubtreeIfNeeded()
            setAccessibilityLabel("\(skin.name)，点击固定资源面板")
        }
        let mood = cpu < 35 ? "relaxed" : cpu < 80 ? "focused" : "busy"
        if mood != currentMood {
            currentMood = mood
            CATransaction.begin(); CATransaction.setDisableActions(true)
            face.contents = Artwork.shared.image(skin.asset("face-" + mood))
            CATransaction.commit()
        }
        setAccessibilityValue("CPU \(Int(cpu))%，\(cpu < 35 ? "放松" : cpu < 80 ? "忙碌" : "高负载")")
        updateRotation()
    }

    private func updateRotation() {
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let desiredDuration = 5 / (0.35 + pow(cpu / 100, 1.7) * 9)
        guard !animate || reduced || abs(desiredDuration - rotationDuration) > 0.1 || rotor.animation(forKey: "spin") == nil else { return }
        if let presented = rotor.presentation(), let angle = presented.value(forKeyPath: "transform.rotation.z") as? Double { savedAngle = angle }
        rotor.removeAnimation(forKey: "spin")
        CATransaction.begin(); CATransaction.setDisableActions(true)
        rotor.transform = CATransform3DMakeRotation(savedAngle, 0, 0, 1)
        CATransaction.commit()
        guard animate, !reduced else { rotationDuration = 0; return }
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = savedAngle
        spin.toValue = savedAngle + .pi * 2
        spin.duration = max(0.45, desiredDuration)
        spin.repeatCount = .infinity
        spin.timingFunction = CAMediaTimingFunction(name: .linear)
        rotor.add(spin, forKey: "spin")
        rotationDuration = desiredDuration
    }
}
