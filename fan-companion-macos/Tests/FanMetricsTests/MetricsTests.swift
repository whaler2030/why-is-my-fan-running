import XCTest
@testable import FanMetrics

final class MetricsTests: XCTestCase {
    func testCPURequiresTwoSamplesAndHandlesCounterWrap() {
        XCTAssertNil(MetricsMath.cpuPercent(previous: nil, current: .init(user: 10, system: 0, idle: 90)))
        let previous = CPUTicks(user: UInt32.max - 4, system: 0, idle: 100)
        let current = CPUTicks(user: 5, system: 0, idle: 110)
        XCTAssertEqual(MetricsMath.cpuPercent(previous: previous, current: current)!, 50, accuracy: 0.001)
        XCTAssertNil(MetricsMath.cpuPercent(previous: current, current: current))
    }

    func testProcessCPUIsNormalizedAndRejectsStaleOrResetCounters() {
        XCTAssertEqual(MetricsMath.processCPU(previous: 0, current: 2_000_000_000, elapsed: 2, logicalCores: 8), 12.5)
        XCTAssertEqual(MetricsMath.processCPU(previous: 100, current: 10, elapsed: 2, logicalCores: 8), 0)
        XCTAssertEqual(MetricsMath.processCPU(previous: 0, current: 100, elapsed: 0, logicalCores: 8), 0)
        XCTAssertEqual(MetricsMath.processCPU(previous: 0, current: 100, elapsed: 60, logicalCores: 8), 0)
    }

    func testPIDReuseDoesNotInheritAnotherProcessCPU() {
        let old = ProcessIdentity(pid: 42, startedAt: 10)
        let new = ProcessIdentity(pid: 42, startedAt: 20)
        let current = ProcessCounter(identity: new, cpuNanoseconds: 5_000_000_000, memoryBytes: 100, name: "new", executablePath: "")
        let apps = MetricsMath.applications(current: [current], previous: [old: 1], elapsed: 2, logicalCores: 8)
        XCTAssertEqual(apps.first?.cpuPercent, 0)
    }

    func testHelpersGroupUnderOutermostBundleWithoutMergingSystemProcesses() {
        let one = ProcessIdentity(pid: 1, startedAt: 1)
        let two = ProcessIdentity(pid: 2, startedAt: 1)
        let processes = [
            ProcessCounter(identity: one, cpuNanoseconds: 1_000_000_000, memoryBytes: 100, name: "Editor", executablePath: "/Applications/Editor.app/Contents/MacOS/Editor"),
            ProcessCounter(identity: two, cpuNanoseconds: 1_000_000_000, memoryBytes: 200, name: "Helper", executablePath: "/Applications/Editor.app/Contents/Frameworks/Helper.app/Contents/MacOS/Helper"),
        ]
        let apps = MetricsMath.applications(current: processes, previous: [one: 0, two: 0], elapsed: 2, logicalCores: 4)
        XCTAssertEqual(apps.count, 1)
        XCTAssertEqual(apps[0].name, "Editor")
        XCTAssertEqual(apps[0].memoryBytes, 300)
        XCTAssertEqual(apps[0].cpuPercent, 25)
        XCTAssertEqual(apps[0].processCount, 2)
        XCTAssertNil(MetricsMath.applicationBundle(in: "/usr/libexec/WindowServer"))
    }

    func testMemoryExcludesReclaimablePagesAndNeverUnderflows() {
        XCTAssertEqual(MetricsMath.usedMemory(active: 100, inactive: 50, speculative: 10, wired: 20, compressed: 30, purgeable: 10, external: 50, pageSize: 4096, physical: 1_000_000), 150 * 4096)
        XCTAssertEqual(MetricsMath.usedMemory(active: 1, inactive: 0, speculative: 0, wired: 0, compressed: 0, purgeable: 5, external: 5, pageSize: 4096, physical: 1_000_000), 0)
        XCTAssertEqual(MetricsMath.usedMemory(active: 1000, inactive: 0, speculative: 0, wired: 0, compressed: 0, purgeable: 0, external: 0, pageSize: 4096, physical: 1024), 1024)
    }
}
