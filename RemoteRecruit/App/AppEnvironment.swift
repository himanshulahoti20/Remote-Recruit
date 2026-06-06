// RemoteRecruit/App/AppEnvironment.swift

import SwiftUI

/// Lightweight service locator injected through the SwiftUI environment.
/// ViewModels never reach into this directly — the root view reads it and passes
/// the concrete services into ViewModel initializers (constructor injection).
struct AppEnvironment {
    let jobService: JobServiceProtocol

    /// Production configuration backed by live network services.
    static let live = AppEnvironment(jobService: RemotiveJobService())

    /// Preview/test configuration backed by in-memory mock services.
    static let mock = AppEnvironment(jobService: MockJobService())
}

// MARK: - Environment plumbing

private struct AppEnvironmentKey: EnvironmentKey {
    /// Default to mock so SwiftUI previews never hit the network.
    static let defaultValue: AppEnvironment = .mock
}

extension EnvironmentValues {
    var appEnvironment: AppEnvironment {
        get { self[AppEnvironmentKey.self] }
        set { self[AppEnvironmentKey.self] = newValue }
    }
}
