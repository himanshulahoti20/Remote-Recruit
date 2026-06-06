// RemoteRecruit/Views/JobDetailView.swift

import SwiftUI

/// Detailed view for a single job, with apply / save actions and sharing.
struct JobDetailView: View {
    @StateObject private var viewModel: JobDetailViewModel

    init(job: Job, environment: AppEnvironment) {
        _viewModel = StateObject(
            wrappedValue: JobDetailViewModel(job: job, service: environment.jobService)
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                hero
                infoGrid
                description
                tags
            }
            .padding(20)
            .padding(.bottom, 8)
        }
        .navigationTitle("Job Details")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            bottomBar
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                shareButton
            }
        }
        .task {
            await viewModel.loadDetailIfNeeded()
        }
    }

    private var job: Job { viewModel.job }

    // MARK: - Hero

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            AsyncCompanyLogo(url: job.companyLogoUrl, size: 72, monogram: job.monogram)
            Text(job.title)
                .font(.title2.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Image(systemName: "building.2")
                Text(job.companyName)
                Text("·")
                Image(systemName: "mappin.and.ellipse")
                Text(job.locationDisplay)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Info grid

    private var infoGrid: some View {
        HStack(spacing: 12) {
            infoChip(icon: "dollarsign.circle", title: "Salary", value: job.salaryDisplay)
            infoChip(icon: "clock", title: "Type", value: job.jobType.isEmpty ? "—" : job.jobType)
            infoChip(icon: "calendar", title: "Posted", value: job.formattedPublicationDate)
        }
    }

    private func infoChip(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    // MARK: - Description

    @ViewBuilder private var description: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Description")
                .font(.headline)
            if viewModel.isLoadingDetail {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Loading full description…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Text(viewModel.descriptionAttributed)
                .font(.body)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Tags

    @ViewBuilder private var tags: some View {
        if !job.tags.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Tags")
                    .font(.headline)
                FlowLayout(spacing: 8) {
                    ForEach(job.tags, id: \.self) { tag in
                        TagPill(text: tag, color: .purple)
                    }
                }
            }
        }
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                viewModel.openJobURL()
            } label: {
                Label("Apply Now", systemImage: "arrow.up.right.square")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(job.url.isEmpty)

            Button {
                viewModel.toggleSave()
            } label: {
                Image(systemName: viewModel.isSaved ? "bookmark.fill" : "bookmark")
                    .font(.headline)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 14)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(viewModel.isSaved ? "Remove bookmark" : "Save job")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }

    // MARK: - Share

    @ViewBuilder private var shareButton: some View {
        if let url = URL(string: job.url), !job.url.isEmpty {
            ShareLink(item: url, subject: Text(job.title), message: Text("\(job.title) at \(job.companyName)")) {
                Image(systemName: "square.and.arrow.up")
            }
        } else {
            ShareLink(item: "\(job.title) at \(job.companyName)") {
                Image(systemName: "square.and.arrow.up")
            }
        }
    }
}

#Preview {
    NavigationStack {
        JobDetailView(job: MockJobService.sampleJobs[0], environment: .mock)
    }
    .environment(\.appEnvironment, .mock)
}
