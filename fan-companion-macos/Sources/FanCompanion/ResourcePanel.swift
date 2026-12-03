import AppKit
import SwiftUI
import FanMetrics

@MainActor
final class ApplicationIcons {
    static let shared = ApplicationIcons()
    private var cache: [String: NSImage] = [:]
    func icon(for app: ApplicationReading) -> NSImage {
        if let icon = cache[app.id] { return icon }
        let image: NSImage
        if let path = app.bundlePath { image = NSWorkspace.shared.icon(forFile: path) }
        else { image = NSImage(systemSymbolName: "terminal", accessibilityDescription: nil) ?? NSImage() }
        image.size = NSSize(width: 32, height: 32)
        if cache.count > 80 { cache.removeAll() }
        cache[app.id] = image
        return image
    }
}

struct ResourcePanelView: View {
    @ObservedObject var store: MetricsStore
    let onHover: (Bool) -> Void
    let onPin: () -> Void
    let onClose: () -> Void
    let openActivityMonitor: () -> Void
    private var theme: SkinPalette { store.skin.palette }
    private var panelRadius: CGFloat { store.skin.isPixel ? 6 : 27 }
    private var headingFont: Font {
        switch store.skin {
        case .cream, .felt: .custom("ZCOOLKuaiLe-Regular", size: 23)
        case .silver: .system(size: 22, weight: .semibold, design: .rounded)
        case .pixel: .system(size: 22, weight: .bold, design: .monospaced)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Image(systemName: "fanblades.fill").font(.system(size: 25)).foregroundStyle(theme.accent)
                Text(store.status).font(headingFont).lineLimit(1)
                Spacer(minLength: 0)
                Button(action: onPin) { Image(systemName: store.isPinned ? "pin.fill" : "pin").frame(width: 24, height: 26) }
                    .buttonStyle(.plain).foregroundStyle(theme.accent)
                    .accessibilityLabel(store.isPinned ? "取消固定面板" : "固定面板")
                    .help(store.isPinned ? "取消固定，移开鼠标后收起" : "固定面板，方便查看")
                Button(action: onClose) { Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)).frame(width: 22, height: 26) }
                    .buttonStyle(.plain).foregroundStyle(theme.muted).accessibilityLabel("收起资源面板")
            }
            VStack(spacing: 14) {
                metric(icon: "cpu", title: "CPU", value: DisplayFormat.cpu(store.snapshot.cpuPercent))
                metric(icon: "memorychip", title: "内存", value: memoryValue)
            }
            Divider().overlay(theme.muted.opacity(0.12))
            HStack {
                Text("资源占用排行").font(.system(size: 15, weight: .semibold))
                Spacer()
                Picker("排行依据", selection: $store.ranking) {
                    ForEach(MetricsStore.Ranking.allCases) { item in Text(item.rawValue).tag(item) }
                }.pickerStyle(.segmented).labelsHidden().frame(width: 110)
            }
            VStack(spacing: 0) {
                if store.topApplications.isEmpty {
                    Text("正在读取进程…").foregroundStyle(theme.muted).frame(maxWidth: .infinity, minHeight: 143)
                } else {
                    ForEach(Array(store.topApplications.enumerated()), id: \.element.id) { index, app in
                        HStack(spacing: 10) {
                            Image(nsImage: ApplicationIcons.shared.icon(for: app)).resizable().scaledToFit().frame(width: 30, height: 30)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.name).font(.system(size: 14)).lineLimit(1).truncationMode(.middle)
                                if app.processCount > 1 { Text("含 \(app.processCount) 个进程").font(.system(size: 10)).foregroundStyle(theme.muted) }
                            }
                            Spacer(minLength: 4)
                            Text(store.ranking == .cpu ? String(format: "%.1f%%", app.cpuPercent) : DisplayFormat.memory(app.memoryBytes))
                                .font(.system(size: 15, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(theme.accent)
                        }.frame(height: 47)
                            .accessibilityElement(children: .combine)
                        if index < store.topApplications.count - 1 { Divider().opacity(0.45) }
                    }
                }
            }
            Button(action: openActivityMonitor) {
                Label("打开活动监视器", systemImage: "waveform.path.ecg")
                    .font(.system(size: 14, weight: .semibold)).frame(maxWidth: .infinity).padding(.vertical, 11)
                    .foregroundStyle(theme.buttonInk)
                    .background(theme.accent, in: RoundedRectangle(cornerRadius: store.skin.isPixel ? 3 : 24))
            }.buttonStyle(.plain)
            HStack(spacing: 5) {
                Circle().fill(theme.accent).frame(width: 5, height: 5)
                Text(store.snapshot.cpuPercent == nil ? "采样中" : "实时 · 每 2 秒更新")
                Spacer(minLength: 4)
                Menu {
                    ForEach(FanSkin.allCases) { skin in
                        Button { store.selectSkin(skin) } label: {
                            if store.skin == skin { Label(skin.name, systemImage: "checkmark") }
                            else { Text(skin.name) }
                        }
                    }
                } label: {
                    Label("换肤", systemImage: "tshirt")
                }
                .menuStyle(.borderlessButton).fixedSize()
                .accessibilityLabel("更换皮肤，当前\(store.skin.name)")
                .help("当前皮肤：\(store.skin.name)；选择会自动保存")
                Image(systemName: "info.circle")
                    .help("CPU 按整机所有逻辑核心总容量归一化。应用含可读取的辅助进程；内存为物理占用。当前可读取 \(store.snapshot.readableProcessCount) 个进程，\(store.snapshot.skippedProcessCount) 个进程受系统保护或已退出。角色动画随 CPU 负载变化，不代表硬件风扇实际转速。")
            }.font(.system(size: 10)).foregroundStyle(theme.muted)
        }
        .padding(22).frame(width: 360)
        .foregroundStyle(theme.ink)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: panelRadius))
        .overlay(RoundedRectangle(cornerRadius: panelRadius).strokeBorder(theme.ink.opacity(store.skin.isPixel ? 0.6 : 0.08), lineWidth: store.skin.isPixel ? 2 : 1))
        .onHover(perform: onHover)
        .tint(theme.accent)
        .preferredColorScheme(store.skin.isPixel ? .dark : .light)
    }

    private var memoryValue: String {
        guard let used = store.snapshot.usedMemoryBytes else { return "—" }
        return "\(String(format: "%.1f", Double(used) / 1_073_741_824)) / \(DisplayFormat.totalMemory(store.snapshot.totalMemoryBytes))"
    }

    private func metric(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: icon).font(.system(size: 23)).foregroundStyle(theme.accent).frame(width: 28)
            Text(title).font(.system(size: 16)).frame(width: 44, alignment: .leading)
            Text(value).font(.system(size: 20, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(theme.accent)
            Spacer(minLength: 0)
        }.accessibilityElement(children: .combine)
    }
}
