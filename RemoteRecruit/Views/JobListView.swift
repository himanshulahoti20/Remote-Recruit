// RemoteRecruit/Views/JobListView.swift

import SwiftUI

/// Root screen: searchable, filterable list of remote jobs.
struct JobListView: View {
    @StateObject private var viewModel: JobListViewModel
    @Environment(\.appEnvironment) private var appEnvironment

    init(environment: AppEnvironment) {
        _viewModel = StateObject(wrappedValue: JobListViewModel(service: environment.jobService))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                categoryFilter
                Divider()
                content
            }
            .navigationTitle("Remote Jobs")
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search jobs or companies"
            )
            .navigationDestination(for: Job.self) { job in
                JobDetailView(job: job, environment: appEnvironment)
            }
        }
    }

    // MARK: - Category filter

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.categories, id: \.self) { category in
                    categoryPill(category)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private func categoryPill(_ category: String) -> some View {
        let isSelected = viewModel.selectedCategory == category
        return Button {
            viewModel.selectCategory(category)
        } label: {
            Text(category)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.accentColor : Color(.secondarySystemBackground))
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Content / state overlays

    @ViewBuilder private var content: some View {
        switch viewModel.viewState {
        case .idle, .loading:
            loadingView
        case .error(let message):
            ErrorStateView(message: message) {
                viewModel.retry()
            }
        case .empty:
            EmptyStateView(
                icon: "briefcase",
                title: "No Jobs Found",
                subtitle: "Try a different search or category"
            )
        case .loaded:
            if viewModel.filteredJobs.isEmpty {
                EmptyStateView(
                    icon: "briefcase",
                    title: "No Jobs Found",
                    subtitle: "Try a different search or category"
                )
            } else {
                jobList
            }
        }
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Finding remote jobs…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var jobList: some View {
        List {
            ForEach(viewModel.filteredJobs) { job in
                NavigationLink(value: job) {
                    JobRowView(job: job)
                }
            }
        }
        .listStyle(.plain)
        .refreshable {
            await viewModel.refresh()
        }
    }
}

#Preview {
    JobListView(environment: .mock)
        .environment(\.appEnvironment, .mock)
}
