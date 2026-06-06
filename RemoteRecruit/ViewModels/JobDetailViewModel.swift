// RemoteRecruit/ViewModels/JobDetailViewModel.swift

import Foundation
#if canImport(UIKit)
import UIKit
#endif

@MainActor
final class JobDetailViewModel: ObservableObject {
    @Published var job: Job
    @Published var isLoadingDetail: Bool = false
    @Published var isSaved: Bool = false
    /// HTML/Markdown description parsed once into an `AttributedString`. Cached
    /// here (rather than recomputed in the view body) to avoid expensive
    /// re-parsing on every render — the source of SwiftUI AttributeGraph cycles.
    @Published private(set) var descriptionAttributed: AttributedString

    private let service: JobServiceProtocol
    private let persistence: PersistenceService
    /// Injectable so tests can verify URL handling without launching Safari.
    private let urlOpener: @MainActor (URL) -> Void

    init(
        job: Job,
        service: JobServiceProtocol,
        persistence: PersistenceService = UserDefaultsPersistence(),
        urlOpener: @escaping @MainActor (URL) -> Void = { url in
            #if canImport(UIKit)
            UIApplication.shared.open(url)
            #endif
        }
    ) {
        self.job = job
        self.service = service
        self.persistence = persistence
        self.urlOpener = urlOpener
        self.isSaved = persistence.savedJobIDs().contains(job.id)
        // Cheap, synchronous, update-safe initial value. The rich HTML-parsed
        // version is built later in `prepareDescription()` (off the update cycle).
        self.descriptionAttributed = AttributedString(HTMLConverter.plainText(from: job.description))
    }

    /// Builds the displayable description by parsing HTML. Foreground color is
    /// cleared so the text adapts to light/dark mode; falls back to plain text.
    ///
    /// Must run off the SwiftUI update cycle (the HTML parser spins a WebKit run
    /// loop), so this is invoked from `.task`, never from `init` or `body`.
    static func makeAttributedDescription(from html: String) -> AttributedString {
        guard let nsAttributed = HTMLConverter.attributedString(from: html) else {
            return AttributedString(HTMLConverter.plainText(from: html))
        }
        var attributed = AttributedString(nsAttributed)
        attributed.foregroundColor = nil
        return attributed
    }

    /// Upgrades the plain-text placeholder to the rich, HTML-parsed description.
    /// Safe to call from `.task` (after the view has rendered).
    func prepareDescription() {
        descriptionAttributed = JobDetailViewModel.makeAttributedDescription(from: job.description)
    }

    /// Persists/removes this job from the saved set and reflects the new state.
    func toggleSave() {
        persistence.toggleSaved(id: job.id)
        isSaved = persistence.savedJobIDs().contains(job.id)
    }

    /// Opens the external job posting URL.
    func openJobURL() {
        let trimmed = job.url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = URL(string: trimmed) else { return }
        urlOpener(url)
    }

    /// Called from the view's `.task`. Optionally re-fetches the full job record
    /// when the description looks truncated, then builds the rich, HTML-parsed
    /// description. Runs after the view has rendered, so the WebKit-backed parse
    /// never executes during a SwiftUI update.
    func loadDetailIfNeeded() async {
        // Yield once to guarantee we're off the initial view-update cycle before
        // the HTML parser (which spins a run loop) runs.
        await Task.yield()
        guard !Task.isCancelled else { return }

        if job.plainDescription.count < 200 {
            isLoadingDetail = true
            if let full = try? await service.fetchJobDetail(id: job.id) {
                guard !Task.isCancelled else {
                    isLoadingDetail = false
                    return
                }
                job = full
            }
            isLoadingDetail = false
        }

        guard !Task.isCancelled else { return }
        prepareDescription()
    }
}
