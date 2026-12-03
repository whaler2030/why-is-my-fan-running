import AppKit
import SwiftUI

@MainActor
final class CompanionPanel: NSPanel {
    var onCancel: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) {
        if let onCancel { onCancel() } else { orderOut(nil) }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private let store = MetricsStore()
    private var statusItem: NSStatusItem!
    private var companion: CompanionPanel!
    private var fanView: FanView!
    private var resourcePanel: CompanionPanel!
    private var hideWork: DispatchWorkItem?
    private var pointerOnFan = false
    private var pointerOnPanel = false
    private var sleeping = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        createStatusItem()
        createCompanion()
        createResourcePanel()
        store.onSample = { [weak self] in self?.refreshAppearance() }
        store.onSkinChange = { [weak self] in self?.refreshAppearance() }
        store.start()
        let notifications = NSWorkspace.shared.notificationCenter
        notifications.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        notifications.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
        notifications.addObserver(self, selector: #selector(refreshMotion), name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        companion.orderFrontRegardless()
        refreshAppearance()
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.stop()
        hideWork?.cancel()
        savePosition()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        companion.orderFrontRegardless()
        refreshAppearance()
        return true
    }

    private func panel(size: NSSize, title: String) -> CompanionPanel {
        let panel = CompanionPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.title = title
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hasShadow = false
        return panel
    }

    private func createCompanion() {
        companion = panel(size: NSSize(width: 168, height: 168), title: "奶油风扇精灵")
        companion.delegate = self
        fanView = FanView(frame: NSRect(x: 0, y: 0, width: 168, height: 168))
        fanView.autoresizingMask = [.width, .height]
        fanView.onHover = { [weak self] inside in
            guard let self else { return }
            self.pointerOnFan = inside
            if inside { self.showResources() } else { self.scheduleHide() }
        }
        fanView.onClick = { [weak self] in self?.togglePin() }
        fanView.onDragStart = { [weak self] in self?.resourcePanel?.orderOut(nil) }
        fanView.onDragEnd = { [weak self] in
            guard let self else { return }
            self.savePosition()
            if self.store.isPinned { self.showResources() }
        }
        fanView.contextMenuProvider = { [weak self] in self?.makeMenu() ?? NSMenu() }
        companion.contentView = fanView
        restorePosition()
    }

    private func createResourcePanel() {
        resourcePanel = panel(size: NSSize(width: 360, height: 440), title: "奶油风扇精灵 · 实时资源")
        resourcePanel.hasShadow = true
        resourcePanel.onCancel = { [weak self] in self?.closeResources() }
        let view = ResourcePanelView(store: store, onHover: { [weak self] inside in
            guard let self else { return }
            self.pointerOnPanel = inside
            if inside { self.hideWork?.cancel() } else { self.scheduleHide() }
        }, onPin: { [weak self] in self?.togglePin() }, onClose: { [weak self] in self?.closeResources() },
        openActivityMonitor: { [weak self] in self?.openActivityMonitor() })
        let host = NSHostingView(rootView: view)
        resourcePanel.contentView = host
        resourcePanel.setContentSize(NSSize(width: 360, height: host.fittingSize.height))
    }

    private func createStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "fanblades.fill", accessibilityDescription: "奶油风扇精灵")
        statusItem.button?.image?.isTemplate = true
        statusItem.button?.toolTip = "奶油风扇精灵"
        statusItem.menu = makeMenu()
        statusItem.menu?.delegate = self
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        let summary = NSMenuItem(title: "CPU \(DisplayFormat.cpu(store.snapshot.cpuPercent)) · 内存 \(store.snapshot.usedMemoryBytes.map(DisplayFormat.memory) ?? "—")", action: nil, keyEquivalent: "")
        menu.addItem(summary)
        menu.addItem(.separator())
        addItem(companion?.isVisible == true ? "隐藏桌面精灵" : "显示桌面精灵", action: #selector(toggleCompanion), to: menu)
        addItem(store.isPinned ? "取消固定资源面板" : "固定资源面板", action: #selector(togglePin), to: menu)
        let skinItem = NSMenuItem(title: "更换皮肤 · \(store.skin.name)", action: nil, keyEquivalent: "")
        let skins = NSMenu()
        for skin in FanSkin.allCases {
            let item = NSMenuItem(title: skin.name, action: #selector(selectSkin(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = skin.rawValue
            item.state = store.skin == skin ? .on : .off
            skins.addItem(item)
        }
        skinItem.submenu = skins
        menu.addItem(skinItem)
        addItem("打开活动监视器", action: #selector(openActivityMonitor), to: menu)
        menu.addItem(.separator())
        addItem("退出奶油风扇精灵", action: #selector(quit), key: "q", to: menu)
        return menu
    }

    private func addItem(_ title: String, action: Selector, key: String = "", to menu: NSMenu) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let updated = makeMenu()
        menu.removeAllItems()
        for item in updated.items { updated.removeItem(item); menu.addItem(item) }
    }

    private func showResources() {
        hideWork?.cancel()
        guard companion.isVisible else { return }
        positionResources()
        resourcePanel.orderFrontRegardless()
    }

    private func scheduleHide() {
        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.store.isPinned, !self.pointerOnFan, !self.pointerOnPanel else { return }
                self.resourcePanel.orderOut(nil)
            }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(400), execute: work)
    }

    private func closeResources() {
        store.isPinned = false
        pointerOnPanel = false
        resourcePanel.orderOut(nil)
    }

    @objc private func togglePin() {
        store.isPinned.toggle()
        if store.isPinned { companion.orderFrontRegardless(); showResources(); resourcePanel.makeKeyAndOrderFront(nil) }
        else { scheduleHide() }
    }

    @objc private func toggleCompanion() {
        if companion.isVisible { companion.orderOut(nil); closeResources() }
        else { companion.orderFrontRegardless() }
        refreshAppearance()
    }

    @objc private func openActivityMonitor() {
        let url = URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }
    @objc private func selectSkin(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let skin = FanSkin(rawValue: raw) else { return }
        store.selectSkin(skin)
    }
    @objc private func quit() { NSApplication.shared.terminate(nil) }
    @objc private func willSleep() { sleeping = true; store.stop(); refreshAppearance() }
    @objc private func didWake() { sleeping = false; store.start(); refreshAppearance() }
    @objc private func refreshMotion() { refreshAppearance() }

    private func refreshAppearance() {
        fanView?.update(cpu: store.animationCPU, animate: companion?.isVisible == true && !sleeping, skin: store.skin)
        companion?.title = store.skin.name
        statusItem?.button?.toolTip = "\(store.skin.name) · CPU \(DisplayFormat.cpu(store.snapshot.cpuPercent))"
    }

    private func positionResources() {
        let visible = (companion.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width = resourcePanel.frame.width
        let height = resourcePanel.frame.height
        let left = companion.frame.minX - width + 18
        let preferredX = left >= visible.minX + 12 ? left : companion.frame.maxX - 18
        let x = min(max(visible.minX + 12, preferredX), visible.maxX - width - 12)
        let y = min(max(visible.minY + 12, companion.frame.minY + 25), visible.maxY - height - 12)
        resourcePanel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func restorePosition() {
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let defaults = UserDefaults.standard
        let x = defaults.object(forKey: "companion.x") == nil ? visible.maxX - 190 : defaults.double(forKey: "companion.x")
        let y = defaults.object(forKey: "companion.y") == nil ? visible.minY + 28 : defaults.double(forKey: "companion.y")
        companion.setFrameOrigin(NSPoint(x: min(max(visible.minX, x), visible.maxX - 168), y: min(max(visible.minY, y), visible.maxY - 168)))
    }
    private func savePosition() {
        guard let companion else { return }
        UserDefaults.standard.set(companion.frame.minX, forKey: "companion.x")
        UserDefaults.standard.set(companion.frame.minY, forKey: "companion.y")
    }
    func windowDidMove(_ notification: Notification) {
        if resourcePanel?.isVisible == true { positionResources() }
    }
}
