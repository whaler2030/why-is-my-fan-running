import CSystemMetrics
import Foundation
import FanMetrics

@main
enum Probe {
    static func main() async {
        let args = CommandLine.arguments
        if let index = args.firstIndex(of: "--pid"), args.count > index + 1, let pid = Int32(args[index + 1]) {
            let seconds = args.firstIndex(of: "--seconds").flatMap { args.count > $0 + 1 ? Double(args[$0 + 1]) : nil } ?? 10
            var first = FCProcessReading()
            guard FCReadProcess(pid, &first) else { print("process_unavailable"); return }
            let start = ProcessInfo.processInfo.systemUptime
            try? await Task.sleep(for: .seconds(seconds))
            var last = FCProcessReading()
            guard FCReadProcess(pid, &last), last.start_time == first.start_time else { print("process_changed"); return }
            let elapsed = ProcessInfo.processInfo.systemUptime - start
            let cpu = Double(last.cpu_nanoseconds - first.cpu_nanoseconds) / 1e9 / elapsed * 100
            let record: [String: Any] = ["pid": pid, "elapsedSeconds": elapsed,
                "cpuPercentOneLogicalCore": cpu, "physicalFootprintMB": Double(last.footprint_bytes) / 1e6,
                "residentMB": Double(last.resident_bytes) / 1e6]
            let data = try! JSONSerialization.data(withJSONObject: record, options: [.prettyPrinted, .sortedKeys])
            print(String(decoding: data, as: UTF8.self))
            return
        }
        let sampler = SystemSampler()
        for _ in 0..<3 {
            let snapshot = await sampler.sample()
            print("cpu=\(snapshot.cpuPercent.map { String(format: "%.1f", $0) } ?? "warming-up") memoryGB=\(Double(snapshot.usedMemoryBytes ?? 0) / 1e9) readable=\(snapshot.readableProcessCount) skipped=\(snapshot.skippedProcessCount) samplingMS=\(String(format: "%.2f", snapshot.sampleMilliseconds))")
            try? await Task.sleep(for: .seconds(2))
        }
    }
}
