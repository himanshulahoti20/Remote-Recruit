// RemoteRecruitTests/JobDetailViewModelTests.swift

import XCTest
@testable import RemoteRecruit

@MainActor
final class JobDetailViewModelTests: XCTestCase {

    private var suiteName: String = ""
    private var defaults: UserDefaults!
    private var persistence: UserDefaultsPersistence!

    override func setUp() {
        super.setUp()
        suiteName = "JobDetailViewModelTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        persistence = UserDefaultsPersistence(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        persistence = nil
        super.tearDown()
    }

    private func makeJob(id: Int = 42) -> Job {
        Job(id: id, title: "iOS Engineer", companyName: "Apple",
            candidateRequiredLocation: "Worldwide", salary: "$150k",
            description: "Build apps", jobType: "Full-time",
            url: "https://example.com/\(id)", companyLogoUrl: nil,
            tags: ["Engineering"], publicationDate: "2026-06-01T09:00:00")
    }

    func test_toggleSave_persists() {
        let job = makeJob()
        let viewModel = JobDetailViewModel(job: job, service: MockJobService(),
                                           persistence: persistence)
        XCTAssertFalse(viewModel.isSaved)

        viewModel.toggleSave()

        XCTAssertTrue(viewModel.isSaved)
        XCTAssertTrue(persistence.savedJobIDs().contains(job.id))
    }

    func test_toggleSave_unpersists() {
        let job = makeJob()
        let viewModel = JobDetailViewModel(job: job, service: MockJobService(),
                                           persistence: persistence)
        viewModel.toggleSave()
        XCTAssertTrue(viewModel.isSaved)

        viewModel.toggleSave()

        XCTAssertFalse(viewModel.isSaved)
        XCTAssertFalse(persistence.savedJobIDs().contains(job.id))
    }

    func test_openURL_callsOpenerWithCorrectURL() {
        let job = makeJob(id: 7)
        var openedURL: URL?
        let viewModel = JobDetailViewModel(
            job: job,
            service: MockJobService(),
            persistence: persistence,
            urlOpener: { url in openedURL = url }
        )

        viewModel.openJobURL()

        XCTAssertEqual(openedURL?.absoluteString, "https://example.com/7")
    }

    func test_descriptionAttributed_stripsMarkdownAndHTML() {
        var job = makeJob()
        job = Job(id: job.id, title: job.title, companyName: job.companyName,
                  candidateRequiredLocation: job.candidateRequiredLocation, salary: job.salary,
                  description: "<p>We use **Swift** and <strong>SwiftUI</strong> here.</p>",
                  jobType: job.jobType, url: job.url, companyLogoUrl: job.companyLogoUrl,
                  tags: job.tags, publicationDate: job.publicationDate, category: job.category)
        let viewModel = JobDetailViewModel(job: job, service: MockJobService(),
                                           persistence: persistence)

        // Initial value uses the safe regex strip.
        let initial = String(viewModel.descriptionAttributed.characters)
        XCTAssertFalse(initial.contains("**"), "Markdown bold markers should be removed")
        XCTAssertFalse(initial.contains("<"), "HTML tags should be stripped")
        XCTAssertTrue(initial.contains("Swift"))

        // Rich, HTML-parsed value (built off the update cycle).
        viewModel.prepareDescription()
        let rich = String(viewModel.descriptionAttributed.characters)
        XCTAssertFalse(rich.contains("**"), "Markdown bold markers should be removed")
        XCTAssertFalse(rich.contains("<"), "HTML tags should be stripped")
        XCTAssertTrue(rich.contains("Swift"))
        XCTAssertTrue(rich.contains("SwiftUI"))
    }

    func test_savedState_reflectsExistingPersistence() {
        let job = makeJob(id: 99)
        persistence.toggleSaved(id: 99) // pre-save

        let viewModel = JobDetailViewModel(job: job, service: MockJobService(),
                                           persistence: persistence)

        XCTAssertTrue(viewModel.isSaved)
    }
}
