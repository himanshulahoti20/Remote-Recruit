// RemoteRecruit/App/RemoteRecruitApp.swift

import SwiftUI

@main
struct RemoteRecruitApp: App {
    /// Single live environment for the running app. Swap for `.mock` to demo
    /// without network access.
    private let environment: AppEnvironment = .live

    var body: some Scene {
        WindowGroup {
            JobListView(environment: environment)
                .environment(\.appEnvironment, environment)
        }
    }
}
