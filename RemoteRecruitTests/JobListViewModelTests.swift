// RemoteRecruitTests/JobListViewModelTests.swift

import XCTest
@testable import RemoteRecruit

@MainActor
final class JobListViewModelTests: XCTestCase {

    private func makeSampleJobs() -> [Job] {
        [
            Job(id: 1, title: "iOS Engineer", companyName: "Apple",
                candidateRequiredLocation: "Worldwide", salary: "$150k",
                description: "Build apps", jobType: "Full-time",
                url: "https://example.com/1", companyLogoUrl: nil,
                tags: ["Software Development", "Engineering"], publicationDate: "2026-06-01T09:00:00",
                category: "Software Development"),
            Job(id: 2, title: "Product Designer", companyName: "Figma",
                candidateRequiredLocation: "USA", salary: "",
                description: "Design things", jobType: "Full-time",
                url: "https://example.com/2", companyLogoUrl: nil,
                tags: ["Design", "UX"], publicationDate: "2026-05-30T09:00:00",
                category: "Design"),
            Job(id: 3, title: "Sales Rep", companyName: "HubSpot",
                candidateRequiredLocation: "USA", salary: "$90k",
                description: "Sell things", jobType: "Full-time",
                url: "https://example.com/3", companyLogoUrl: nil,
                tags: ["Sales"], publicationDate: "2026-05-28T09:00:00",
                category: "Sales")
        ]
    }

    func test_initialLoad_setsLoadedState() async {
        let service = MockJobService(jobs: makeSampleJobs(), delayMilliseconds: 0)
        let viewModel = JobListViewModel(service: service)

        await viewModel.loadJobs()

        XCTAssertEqual(viewModel.viewState, .loaded)
        XCTAssertEqual(viewModel.jobs.count, 3)
    }

    func test_searchDebounce_filtersCorrectly() async {
        let service = MockJobService(jobs: makeSampleJobs(), delayMilliseconds: 0)
        let viewModel = JobListViewModel(service: service)
        await viewModel.loadJobs()

        // Client-side filtering (instant feedback) on title + company name.
        viewModel.searchText = "designer"
        XCTAssertEqual(viewModel.filteredJobs.count, 1)
        XCTAssertEqual(viewModel.filteredJobs.first?.companyName, "Figma")

        viewModel.searchText = "hubspot"
        XCTAssertEqual(viewModel.filteredJobs.count, 1)
        XCTAssertEqual(viewModel.filteredJobs.first?.title, "Sales Rep")
    }

    func test_emptyResults_setsEmptyState() async {
        let service = MockJobService(jobs: [], delayMilliseconds: 0)
        let viewModel = JobListViewModel(service: service)

        await viewModel.loadJobs()

        XCTAssertEqual(viewModel.viewState, .empty)
        XCTAssertTrue(viewModel.jobs.isEmpty)
    }

    func test_networkError_setsErrorState() async {
        let service = MockJobService(jobs: [], delayMilliseconds: 0,
                                     errorToThrow: .network(.noNetwork))
        let viewModel = JobListViewModel(service: service)

        await viewModel.loadJobs()

        guard case .error(let message) = viewModel.viewState else {
            return XCTFail("Expected error state, got \(viewModel.viewState)")
        }
        XCTAssertFalse(message.isEmpty)
    }

    func test_refresh_clearsAndReloads() async {
        let service = MockJobService(jobs: makeSampleJobs(), delayMilliseconds: 0)
        let viewModel = JobListViewModel(service: service)
        await viewModel.loadJobs()
        XCTAssertEqual(viewModel.jobs.count, 3)

        await viewModel.refresh()

        XCTAssertEqual(viewModel.viewState, .loaded)
        XCTAssertEqual(viewModel.jobs.count, 3)
    }

    func test_categoryFilter_filtersJobs() async {
        let service = MockJobService(jobs: makeSampleJobs(), delayMilliseconds: 0)
        let viewModel = JobListViewModel(service: service)
        await viewModel.loadJobs()

        viewModel.selectCategory("Design")
        XCTAssertEqual(viewModel.filteredJobs.count, 1)
        XCTAssertEqual(viewModel.filteredJobs.first?.companyName, "Figma")

        viewModel.selectCategory("Engineering")
        XCTAssertEqual(viewModel.filteredJobs.count, 1)
        XCTAssertEqual(viewModel.filteredJobs.first?.companyName, "Apple")

        viewModel.selectCategory("All")
        XCTAssertEqual(viewModel.filteredJobs.count, 3)
    }
}
