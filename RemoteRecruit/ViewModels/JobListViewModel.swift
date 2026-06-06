// RemoteRecruit/ViewModels/JobListViewModel.swift

import Foundation
import Combine

/// Finite set of states the job list UI can be in.
enum ViewState: Equatable {
    case idle
    case loading
    case loaded
    case empty
    case error(String)
}

@MainActor
final class JobListViewModel: ObservableObject {
    @Published var jobs: [Job] = []
    @Published var searchText: String = ""
    @Published var viewState: ViewState = .idle
    @Published var selectedCategory: String = "All"

    /// Categories surfaced in the filter bar. Derived from common Remotive tags.
    let categories = [
        "All",
        "Engineering",
        "Design",
        "Marketing",
        "Customer Support",
        "Sales",
        "Other"
    ]

    private let service: JobServiceProtocol
    private var cancellables = Set<AnyCancellable>()
    private var loadTask: Task<Void, Never>?

    init(service: JobServiceProtocol) {
        self.service = service
        bindSearch()
        loadTask = Task { [weak self] in await self?.loadJobs() }
    }

    deinit {
        loadTask?.cancel()
        cancellables.removeAll()
    }

    // MARK: - Reactive search

    private func bindSearch() {
        $searchText
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .removeDuplicates()
            // The initial empty value is already loaded in `init`, so skip it to
            // avoid a duplicate request on launch.
            .dropFirst()
            .sink { [weak self] query in
                self?.reload(query: query)
            }
            .store(in: &cancellables)
    }

    // MARK: - Derived state

    /// Client-side filtered jobs for instant UI feedback while a network call is
    /// in flight. Applies both the search text and the selected category.
    var filteredJobs: [Job] {
        jobs.filter { matchesSearch($0) && matchesCategory($0) }
    }

    private func matchesSearch(_ job: Job) -> Bool {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return true }
        return job.title.lowercased().contains(query)
            || job.companyName.lowercased().contains(query)
    }

    private func matchesCategory(_ job: Job) -> Bool {
        guard selectedCategory != "All" else { return true }

        // Match against the canonical Remotive `category` field (e.g.
        // "Software Development", "Design", "Sales") — the reliable signal —
        // rather than the free-form `tags` array.
        let jobCategory = job.category.lowercased()

        if selectedCategory == "Other" {
            let knownCategories = ["Engineering", "Design", "Marketing", "Customer Support", "Sales"]
            let matchesKnown = knownCategories.contains { category in
                Self.categoryKeywords(for: category).contains { jobCategory.contains($0) }
            }
            return !matchesKnown
        }

        return Self.categoryKeywords(for: selectedCategory).contains { jobCategory.contains($0) }
    }

    /// Maps each display filter to the substrings that appear in Remotive's
    /// canonical category names.
    private static func categoryKeywords(for category: String) -> [String] {
        switch category {
        case "Engineering":
            // Covers "Software Development", "DevOps / Sysadmin",
            // "Data and Analytics", "Artificial Intelligence", "QA".
            return ["software", "devops", "sysadmin", "data", "artificial intelligence", "qa"]
        case "Design":
            return ["design"]
        case "Marketing":
            return ["marketing"]
        case "Customer Support":
            // Remotive uses "Customer Service".
            return ["customer"]
        case "Sales":
            return ["sales", "business"]
        default:
            return []
        }
    }

    // MARK: - Loading

    func selectCategory(_ category: String) {
        selectedCategory = category
        // Category filtering is client-side, so update the empty/loaded overlay
        // without a new network request.
        if case .loaded = viewState, filteredJobs.isEmpty {
            viewState = .empty
        } else if case .empty = viewState, !filteredJobs.isEmpty {
            viewState = .loaded
        }
    }

    private func reload(query: String) {
        loadTask?.cancel()
        loadTask = Task { [weak self] in await self?.loadJobs(query: query) }
    }

    func loadJobs(query: String = "") async {
        viewState = .loading
        do {
            let result = try await service.fetchJobs(query: query)
            guard !Task.isCancelled else { return }
            jobs = result
            viewState = filteredJobs.isEmpty ? .empty : .loaded
        } catch is CancellationError {
            // Superseded by a newer request — ignore.
        } catch let serviceError as JobServiceError {
            guard !Task.isCancelled else { return }
            viewState = .error(serviceError.userMessage)
        } catch {
            guard !Task.isCancelled else { return }
            viewState = .error("Something went wrong. Please try again.")
        }
    }

    func refresh() async {
        jobs = []
        await loadJobs(query: searchText)
    }

    /// Convenience entry point for retry buttons.
    func retry() {
        reload(query: searchText)
    }
}
