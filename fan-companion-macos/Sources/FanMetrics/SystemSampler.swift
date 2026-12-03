import CSystemMetrics
import Foundation

public actor SystemSampler {
    private var previousTicks: CPUTicks?
    private var previousCounters: [ProcessIdentity: UInt64] = [:]
    private var previousUptime: Double?
    private var metadata: [ProcessIdentity: (name: String, path: String)] = [:]
    private let logicalCores = max(1, ProcessInfo.processInfo.activeProcessorCount)
    private let physicalMemory = ProcessInfo.processInfo.physicalMemory

    public init() {}

    public func reset() {
        previousTicks = nil
        previousCounters = [:]
        previousUptime = nil
    }

    public func sample() -> SystemSnapshot {
        let started = ProcessInfo.processInfo.systemUptime
        let host = FCReadHost()
        let now = ProcessInfo.processInfo.systemUptime
        let elapsed = previousUptime.map { now - $0 } ?? 0
        let ticks = CPUTicks(user: host.user_ticks, system: host.system_ticks, idle: host.idle_ticks, nice: host.nice_ticks)
        let cpu = host.cpu_valid && elapsed <= 10 ? MetricsMath.cpuPercent(previous: previousTicks, current: ticks) : nil
        if host.cpu_valid { previousTicks = ticks }

        var usedMemory: UInt64?
        if host.memory_valid {
            usedMemory = MetricsMath.usedMemory(active: host.active_pages, inactive: host.inactive_pages,
                speculative: host.speculative_pages, wired: host.wired_pages, compressed: host.compressed_pages,
                purgeable: host.purgeable_pages, external: host.external_pages, pageSize: host.page_size, physical: physicalMemory)
        }

        let capacity = max(1024, Int(FCListPIDs(nil, 0)) + 256)
        var pids = [Int32](repeating: 0, count: capacity)
        let count = pids.withUnsafeMutableBufferPointer { FCListPIDs($0.baseAddress, Int32(capacity)) }
        var counters: [ProcessCounter] = []
        counters.reserveCapacity(max(0, Int(count)))
        var skipped = 0
        var liveMetadata: [ProcessIdentity: (name: String, path: String)] = [:]
        for pid in pids.prefix(max(0, min(Int(count), capacity))) where pid > 0 {
            var reading = FCProcessReading()
            guard FCReadProcess(pid, &reading) else { skipped += 1; continue }
            let identity = ProcessIdentity(pid: pid, startedAt: reading.start_time)
            let entry: (name: String, path: String)
            if let cached = metadata[identity] {
                entry = cached
            } else {
                var name = [CChar](repeating: 0, count: 256)
                var path = [CChar](repeating: 0, count: 4096)
                FCReadProcessName(pid, &name, Int32(name.count))
                FCReadProcessPath(pid, &path, Int32(path.count))
                let processName = String(decoding: name.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
                let executable = String(decoding: path.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
                entry = (processName.isEmpty ? "进程 \(pid)" : processName, executable)
            }
            liveMetadata[identity] = entry
            counters.append(ProcessCounter(identity: identity, cpuNanoseconds: reading.cpu_nanoseconds,
                memoryBytes: reading.footprint_bytes, name: entry.name, executablePath: entry.path))
        }
        let applications = MetricsMath.applications(current: counters, previous: previousCounters,
            elapsed: elapsed, logicalCores: logicalCores)
        previousCounters = Dictionary(uniqueKeysWithValues: counters.map { ($0.identity, $0.cpuNanoseconds) })
        previousUptime = now
        metadata = liveMetadata
        return SystemSnapshot(cpuPercent: cpu, usedMemoryBytes: usedMemory, totalMemoryBytes: physicalMemory,
            applications: applications, readableProcessCount: counters.count, skippedProcessCount: skipped,
            timestamp: Date(), sampleMilliseconds: (ProcessInfo.processInfo.systemUptime - started) * 1000)
    }
}
