import Foundation

public struct CPUTicks: Sendable, Equatable {
    public var user, system, idle, nice: UInt32
    public init(user: UInt32, system: UInt32, idle: UInt32, nice: UInt32 = 0) {
        self.user = user; self.system = system; self.idle = idle; self.nice = nice
    }
}

public struct ProcessIdentity: Hashable, Sendable {
    public let pid: Int32
    public let startedAt: UInt64
    public init(pid: Int32, startedAt: UInt64) { self.pid = pid; self.startedAt = startedAt }
}

public struct ProcessCounter: Sendable {
    public let identity: ProcessIdentity
    public let cpuNanoseconds: UInt64
    public let memoryBytes: UInt64
    public let name: String
    public let executablePath: String
    public init(identity: ProcessIdentity, cpuNanoseconds: UInt64, memoryBytes: UInt64, name: String, executablePath: String) {
        self.identity = identity; self.cpuNanoseconds = cpuNanoseconds; self.memoryBytes = memoryBytes
        self.name = name; self.executablePath = executablePath
    }
}

public struct ApplicationReading: Identifiable, Sendable {
    public let id: String
    public var name: String
    public let bundlePath: String?
    public var cpuPercent: Double
    public var memoryBytes: UInt64
    public var processCount: Int
}

public struct SystemSnapshot: Sendable {
    public var cpuPercent: Double?
    public var usedMemoryBytes: UInt64?
    public var totalMemoryBytes: UInt64
    public var applications: [ApplicationReading]
    public var readableProcessCount: Int
    public var skippedProcessCount: Int
    public var timestamp: Date
    public var sampleMilliseconds: Double
    public static let initial = SystemSnapshot(cpuPercent: nil, usedMemoryBytes: nil,
        totalMemoryBytes: ProcessInfo.processInfo.physicalMemory, applications: [],
        readableProcessCount: 0, skippedProcessCount: 0, timestamp: Date(), sampleMilliseconds: 0)
}

public enum MetricsMath {
    public static func cpuPercent(previous: CPUTicks?, current: CPUTicks) -> Double? {
        guard let previous else { return nil }
        let user = UInt64(current.user &- previous.user)
        let system = UInt64(current.system &- previous.system)
        let idle = UInt64(current.idle &- previous.idle)
        let nice = UInt64(current.nice &- previous.nice)
        let total = user + system + idle + nice
        guard total > 0 else { return nil }
        return min(100, max(0, Double(user + system + nice) / Double(total) * 100))
    }

    public static func processCPU(previous: UInt64?, current: UInt64, elapsed: Double, logicalCores: Int) -> Double {
        guard let previous, current >= previous, elapsed > 0, elapsed <= 10, logicalCores > 0 else { return 0 }
        return min(100, Double(current - previous) / 1_000_000_000 / elapsed / Double(logicalCores) * 100)
    }

    public static func usedMemory(active: UInt64, inactive: UInt64, speculative: UInt64, wired: UInt64,
        compressed: UInt64, purgeable: UInt64, external: UInt64, pageSize: UInt64, physical: UInt64) -> UInt64 {
        let occupied = active + inactive + speculative + wired + compressed
        let reclaimable = purgeable + external
        guard occupied > reclaimable else { return 0 }
        return min(physical, (occupied - reclaimable) * pageSize)
    }

    public static func applicationBundle(in executablePath: String) -> String? {
        guard let range = executablePath.range(of: ".app/") else { return nil }
        return String(executablePath[..<range.upperBound].dropLast())
    }

    public static func applications(current: [ProcessCounter], previous: [ProcessIdentity: UInt64],
        elapsed: Double, logicalCores: Int) -> [ApplicationReading] {
        var groups: [String: ApplicationReading] = [:]
        for process in current {
            let bundle = applicationBundle(in: process.executablePath)
            let key = bundle ?? "pid:\(process.identity.pid):\(process.identity.startedAt)"
            let name = bundle.map { URL(fileURLWithPath: $0).deletingPathExtension().lastPathComponent } ?? process.name
            let cpu = processCPU(previous: previous[process.identity], current: process.cpuNanoseconds,
                elapsed: elapsed, logicalCores: logicalCores)
            if var group = groups[key] {
                group.cpuPercent = min(100, group.cpuPercent + cpu)
                group.memoryBytes += process.memoryBytes
                group.processCount += 1
                groups[key] = group
            } else {
                groups[key] = ApplicationReading(id: key, name: name, bundlePath: bundle,
                    cpuPercent: cpu, memoryBytes: process.memoryBytes, processCount: 1)
            }
        }
        return groups.values.sorted { $0.cpuPercent == $1.cpuPercent ? $0.id < $1.id : $0.cpuPercent > $1.cpuPercent }
    }
}
