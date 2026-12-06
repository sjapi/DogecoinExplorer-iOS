//
//  BenchmarkTests.swift
//  DogecoinExplorerUnitTests
//
//  URLSession vs Gabriel under the same conditions. Not part of the normal test run:
//  runs only when the environment has BENCH_REMOTE=1 or BENCH_LOCAL=<base url>.
//  Every result is printed as one line starting with "BENCH ".
//

import XCTest
import Darwin
import UIKit
import GabrielNet

// MARK: - Process load

private struct Load {
    static func cpuSeconds() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        func s(_ t: timeval) -> Double { Double(t.tv_sec) + Double(t.tv_usec) / 1e6 }
        return s(usage.ru_utime) + s(usage.ru_stime)
    }

    static func footprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : 0
    }

    static func threads() -> Int {
        var list: thread_act_array_t?
        var count: mach_msg_type_number_t = 0
        guard task_threads(mach_task_self_, &list, &count) == KERN_SUCCESS, let list else { return 0 }
        vm_deallocate(mach_task_self_, vm_address_t(bitPattern: list), vm_size_t(Int(count) * MemoryLayout<thread_t>.size))
        return Int(count)
    }
}

/// Samples memory and threads every 5 ms while a run is going on.
private final class Sampler: @unchecked Sendable {
    private let lock = NSLock()
    private var running = true
    private(set) var peakMB = 0.0
    private(set) var peakThreads = 0
    private var thread: Thread?

    func start() {
        let t = Thread { [self] in
            while true {
                let mb = Load.footprintMB(), th = Load.threads()
                lock.lock()
                peakMB = max(peakMB, mb); peakThreads = max(peakThreads, th)
                let go = running
                lock.unlock()
                if !go { break }
                usleep(5_000)
            }
        }
        thread = t
        t.start()
    }

    func stop() { lock.lock(); running = false; lock.unlock(); usleep(20_000) }
}

// MARK: - The two clients behind one interface

private protocol Client: AnyObject, Sendable {
    var name: String { get }
    func get(_ url: URL) async throws -> (bytes: Int, proto: String)
    func close()
}

private final class GabrielClient: Client {
    let name = "Gabriel"
    private let api = Gabriel { $0.retry = .none; $0.timeout = 30 }
    func get(_ url: URL) async throws -> (bytes: Int, proto: String) {
        let response = try await api.get(url.absoluteString)
        return (response.body.count, "HTTP/\(Double(response.httpVersion) / 10)")
    }
    func close() {}
}

private final class URLSessionClient: Client {
    let name = "URLSession"
    private let session: URLSession

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 30
        configuration.httpMaximumConnectionsPerHost = 6   // same as Gabriel's default
        session = URLSession(configuration: configuration)
    }

    /// Collects the protocol of its own task: parallel requests each get theirs.
    private final class Metrics: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
        private let lock = NSLock()
        private var name = "?"
        var proto: String { lock.withLock { name } }
        func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) {
            lock.withLock { name = metrics.transactionMetrics.last?.networkProtocolName ?? "?" }
        }
    }

    func get(_ url: URL) async throws -> (bytes: Int, proto: String) {
        let metrics = Metrics()
        let (data, response) = try await session.data(from: url, delegate: metrics)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return (data.count, metrics.proto)
    }

    func close() { session.invalidateAndCancel() }
}

// MARK: - Scenarios

private struct Result {
    var wall: [Double] = []
    var cpu: [Double] = []
    var peakMB = 0.0
    var peakThreads = 0
    var bytes = 0
    var proto = ""
    var errors = 0
}

private enum Shape {
    case cold(URL)                      // new client for each request: DNS + TCP + TLS every time
    case warm(URL, count: Int)          // one client, requests one after another
    case parallel(URL, count: Int)      // one client, all requests at once
}

final class BenchmarkTests: XCTestCase {
    private func makeClient(_ name: String) -> Client {
        name == "Gabriel" ? GabrielClient() : URLSessionClient()
    }

    /// One measured run of a shape with a fresh client.
    private func run(_ shape: Shape, _ clientName: String, into result: inout Result) async {
        let client = makeClient(clientName)
        defer { client.close() }
        let sampler = Sampler()
        sampler.start()
        let cpu0 = Load.cpuSeconds()
        let t0 = Date()
        do {
            switch shape {
            case .cold(let url):
                let r = try await client.get(url)
                result.bytes = r.bytes; result.proto = r.proto
            case .warm(let url, let count):
                for _ in 0..<count {
                    let r = try await client.get(url)
                    result.bytes = r.bytes; result.proto = r.proto
                }
            case .parallel(let url, let count):
                try await withThrowingTaskGroup(of: (Int, String).self) { group in
                    for _ in 0..<count { group.addTask { let r = try await client.get(url); return (r.bytes, r.proto) } }
                    for try await r in group { result.bytes = r.0; result.proto = r.1 }
                }
            }
            // a failed run is counted, not timed: a fast failure would pull the percentiles down
            result.wall.append(Date().timeIntervalSince(t0) * 1000)
            result.cpu.append((Load.cpuSeconds() - cpu0) * 1000)
        } catch {
            result.errors += 1
        }
        sampler.stop()
        result.peakMB = max(result.peakMB, sampler.peakMB)
        result.peakThreads = max(result.peakThreads, sampler.peakThreads)
    }

    /// Runs both clients `iterations` times, alternating which goes first, and prints one line per client.
    private func compare(_ label: String, _ shape: Shape, iterations: Int) async {
        var results = ["Gabriel": Result(), "URLSession": Result()]
        let baselineMB = Load.footprintMB()
        for i in 0..<iterations {
            let order = i.isMultiple(of: 2) ? ["Gabriel", "URLSession"] : ["URLSession", "Gabriel"]
            for name in order { await run(shape, name, into: &results[name]!) }
        }
        for name in ["Gabriel", "URLSession"] {
            let r = results[name]!
            func pct(_ a: [Double], _ p: Double) -> Double {
                guard !a.isEmpty else { return .nan }
                let s = a.sorted(); return s[min(s.count - 1, Int(Double(s.count - 1) * p))]
            }
            let line = String(format: "BENCH %@ | %@ | wall p50 %.1f ms p90 %.1f ms | cpu p50 %.1f ms | mem peak +%.1f MB | threads peak %d | %@ | %d B | errors %d",
                              label, name, pct(r.wall, 0.5), pct(r.wall, 0.9), pct(r.cpu, 0.5),
                              max(0, r.peakMB - baselineMB), r.peakThreads, r.proto, r.bytes, r.errors)
            print(line)
        }
    }

    private var env: [String: String] { ProcessInfo.processInfo.environment }

    func testRemote() async throws {
        try XCTSkipUnless(env["BENCH_REMOTE"] != nil, "set BENCH_REMOTE=1")
        let url = URL(string: env["BENCH_URL"] ?? "https://dogechain.com/api/v1/address/balance/DH5yaieqoZN36fDVciNyRueRGvGLR3mr7L")!
        let (model, version) = await MainActor.run { (UIDevice.current.model, UIDevice.current.systemVersion) }
        print("BENCH device \(model) iOS \(version) thermal \(ProcessInfo.processInfo.thermalState.rawValue)")
        await compare("remote cold x1", .cold(url), iterations: 15)
        await compare("remote warm x10", .warm(url, count: 10), iterations: 8)
        await compare("remote parallel x20", .parallel(url, count: 20), iterations: 8)
        print("BENCH thermal after \(ProcessInfo.processInfo.thermalState.rawValue)")
    }

    func testLocal() async throws {
        try XCTSkipUnless(env["BENCH_LOCAL"] != nil, "set BENCH_LOCAL=http://<mac>:8099")
        let base = env["BENCH_LOCAL"]!
        let small = URL(string: base + "/small")!, big = URL(string: base + "/big")!
        await compare("local small warm x200", .warm(small, count: 200), iterations: 6)
        await compare("local small parallel x100", .parallel(small, count: 100), iterations: 6)
        await compare("local 4MB warm x10", .warm(big, count: 10), iterations: 6)
    }
}
