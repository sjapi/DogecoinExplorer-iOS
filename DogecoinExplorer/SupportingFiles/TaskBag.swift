//
//  TaskBag.swift
//  DogecoinExplorer
//

import Foundation

/// Cancels its tasks when it is freed: a view model that owns one stops its requests when its screen is closed.
final class TaskBag: @unchecked Sendable {
    private let lock = NSLock()
    private var tasks: [Task<Void, Never>] = []
    
    func add(_ task: Task<Void, Never>) {
        lock.lock()
        defer { lock.unlock() }
        tasks.removeAll { $0.isCancelled }
        tasks.append(task)
    }
    
    deinit {
        tasks.forEach { $0.cancel() }
    }
}
