// RemoteRecruit/Views/Components/JobRowView.swift

import SwiftUI

/// A single job cell shown in the list.
struct JobRowView: View {
    let job: Job

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AsyncCompanyLogo(url: job.companyLogoUrl, size: 48, monogram: job.monogram)

            VStack(alignment: .leading, spacing: 4) {
                Text(job.title)
                    .font(.headline)
                    .lineLimit(2)
                    .foregroundStyle(.primary)

                Text("\(job.companyName) · \(job.locationDisplay)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    if !job.jobType.isEmpty {
                        TagPill(text: job.jobType, color: .blue)
                    }
                    if job.salaryDisplay != "Not specified" {
                        TagPill(text: job.salaryDisplay, color: .green)
                    }
                }
                .padding(.top, 2)
            }

            Spacer(minLength: 4)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

#Preview {
    List {
        JobRowView(job: MockJobService.sampleJobs[0])
        JobRowView(job: MockJobService.sampleJobs[2])
    }
    .listStyle(.plain)
}
