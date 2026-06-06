// RemoteRecruit/Services/UserDefaultsPersistence.swift

import Foundation

/// Abstraction for persisting the set of saved (bookmarked) job IDs.
protocol PersistenceService {
    func savedJobIDs() -> Set<Int>
    func toggleSaved(id: Int)
}

/// `UserDefaults`-backed implementation. The backing store is injectable so
/// tests can use an isolated suite instead of `.standard`.
struct UserDefaultsPersistence: PersistenceService {
    private let defaults: UserDefaults
    private let key = "saved_job_ids"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func savedJobIDs() -> Set<Int> {
        let stored = defaults.array(forKey: key) as? [Int] ?? []
        return Set(stored)
    }

    func toggleSaved(id: Int) {
        var ids = savedJobIDs()
        if ids.contains(id) {
            ids.remove(id)
        } else {
            ids.insert(id)
        }
        defaults.set(Array(ids), forKey: key)
    }
}
