import AppKit
import Combine
import FanMetrics

@MainActor
final class MetricsStore: ObservableObject {
    @Published private(set) var snapshot = SystemSnapshot.initial
    @Published var isPinned = false
    @Published var ranking: Ranking = .cpu
    @Published private(set) var skin = FanSkin.restored()
    private let sampler = SystemSampler()
    private var samplingTask: Task<Void, Never>?
    private(set) var animationCPU = 0.0
    var onSample: (() -> Void)?
    var onSkinChange: (() -> Void)?

    func selectSkin(_ skin: FanSkin) {
        guard self.skin != skin else { return }
        self.skin = skin
        UserDefaults.standard.set(skin.rawValue, forKey: FanSkin.preferenceKey)
        onSkinChange?()
    }

    enum Ranking: String, CaseIterable, Identifiable {
        case cpu = "CPU", memory = "内存"
        var id: Self { self }
    }

    var topApplications: [ApplicationReading] {
        let apps = ranking == .cpu ? snapshot.applications : snapshot.applications.sorted {
            $0.memoryBytes == $1.memoryBytes ? $0.id < $1.id : $0.memoryBytes > $1.memoryBytes
        }
        return Array(apps.prefix(3))
    }

    func start() {
        guard samplingTask == nil else { return }
        let sampler = sampler
        samplingTask = Task { [weak self] in
            await sampler.reset()
            while !Task.isCancelled {
                let reading = await sampler.sample()
                guard !Task.isCancelled else { return }
                self?.accept(reading)
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
            }
        }
    }

    func stop() { samplingTask?.cancel(); samplingTask = nil }

    private func accept(_ reading: SystemSnapshot) {
        snapshot = reading
        if let cpu = reading.cpuPercent {
            animationCPU += (cpu - animationCPU) * 0.45
        }
        onSample?()
    }

    var status: String {
        guard let cpu = snapshot.cpuPercent else { return "正在读取状态" }
        if cpu < 35 { return "今天很轻松" }
        if cpu < 80 { return "系统有点忙" }
        return "正在努力散热"
    }
}

enum DisplayFormat {
    static func cpu(_ number: Double?) -> String {
        number.map { String(format: "%.0f%%", $0) } ?? "—"
    }
    static func memory(_ bytes: UInt64) -> String {
        if bytes >= 1_073_741_824 { return String(format: "%.1f GB", Double(bytes) / 1_073_741_824) }
        return String(format: "%.0f MB", Double(bytes) / 1_048_576)
    }
    static func totalMemory(_ bytes: UInt64) -> String { String(format: "%.0f GB", Double(bytes) / 1_073_741_824) }
}
