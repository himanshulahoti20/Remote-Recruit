// RemoteRecruit/Services/MockJobService.swift

import Foundation

/// In-memory `JobServiceProtocol` used by SwiftUI previews and unit tests.
///
/// It is configurable so tests can simulate loaded, empty, and error states
/// without touching the network. A small artificial delay mimics real latency.
final class MockJobService: JobServiceProtocol {
    var jobs: [Job]
    /// Simulated latency in nanoseconds (defaults to 200 ms).
    var simulatedDelayNanoseconds: UInt64
    /// When set, both fetch methods throw this error.
    var errorToThrow: JobServiceError?

    init(
        jobs: [Job] = MockJobService.sampleJobs,
        delayMilliseconds: UInt64 = 200,
        errorToThrow: JobServiceError? = nil
    ) {
        self.jobs = jobs
        self.simulatedDelayNanoseconds = delayMilliseconds * 1_000_000
        self.errorToThrow = errorToThrow
    }

    func fetchJobs(query: String) async throws -> [Job] {
        try await Task.sleep(nanoseconds: simulatedDelayNanoseconds)
        if let errorToThrow { throw errorToThrow }

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return jobs }
        return jobs.filter {
            $0.title.lowercased().contains(trimmed) ||
            $0.companyName.lowercased().contains(trimmed)
        }
    }

    func fetchJobDetail(id: Int) async throws -> Job {
        try await Task.sleep(nanoseconds: simulatedDelayNanoseconds)
        if let errorToThrow { throw errorToThrow }
        guard let job = jobs.first(where: { $0.id == id }) else {
            throw JobServiceError.notFound
        }
        return job
    }
}

// MARK: - Sample data

extension MockJobService {
    static let sampleJobs: [Job] = [
        Job(
            id: 1,
            title: "Senior iOS Engineer",
            companyName: "Spotify",
            candidateRequiredLocation: "Worldwide",
            salary: "$140,000 - $180,000",
            description: "<p>We are looking for a <strong>Senior iOS Engineer</strong> to build delightful experiences in Swift and SwiftUI. You will own features end to end and mentor other engineers.</p><ul><li>5+ years of iOS experience</li><li>Deep knowledge of Swift concurrency</li></ul>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/1",
            companyLogoUrl: "https://logo.clearbit.com/spotify.com",
            tags: ["Software Development", "iOS", "Swift", "Engineering"],
            publicationDate: "2026-06-01T09:00:00",
            category: "Software Development"
        ),
        Job(
            id: 2,
            title: "Product Designer",
            companyName: "Figma",
            candidateRequiredLocation: "USA Only",
            salary: "$110,000 - $150,000",
            description: "<p>Join our design team to craft beautiful, intuitive product experiences. You will collaborate closely with engineering and research.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/2",
            companyLogoUrl: "https://logo.clearbit.com/figma.com",
            tags: ["Design", "UX", "Product Design"],
            publicationDate: "2026-05-30T14:30:00",
            category: "Design"
        ),
        Job(
            id: 3,
            title: "Growth Marketing Manager",
            companyName: "Notion",
            candidateRequiredLocation: "Europe",
            salary: "",
            description: "<p>Lead our growth marketing efforts across paid and organic channels. Own SEO, content, and lifecycle campaigns.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/3",
            companyLogoUrl: "https://logo.clearbit.com/notion.so",
            tags: ["Marketing", "Growth", "SEO"],
            publicationDate: "2026-05-28T08:15:00",
            category: "Marketing"
        ),
        Job(
            id: 4,
            title: "Customer Support Specialist",
            companyName: "Zapier",
            candidateRequiredLocation: "Worldwide",
            salary: "$55,000 - $70,000",
            description: "<p>Help our customers succeed by providing thoughtful, timely support over email and chat.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/4",
            companyLogoUrl: "https://logo.clearbit.com/zapier.com",
            tags: ["Customer Support", "Customer Success"],
            publicationDate: "2026-05-27T11:45:00",
            category: "Customer Service"
        ),
        Job(
            id: 5,
            title: "Account Executive",
            companyName: "HubSpot",
            candidateRequiredLocation: "USA Only",
            salary: "$90,000 - $120,000 + commission",
            description: "<p>Drive new business by building relationships with mid-market customers and closing deals.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/5",
            companyLogoUrl: "https://logo.clearbit.com/hubspot.com",
            tags: ["Sales", "Account Executive", "Business Development"],
            publicationDate: "2026-05-25T16:00:00",
            category: "Sales"
        ),
        Job(
            id: 6,
            title: "Backend Engineer (Go)",
            companyName: "Stripe",
            candidateRequiredLocation: "Worldwide",
            salary: "$150,000 - $200,000",
            description: "<p>Build and scale the payment infrastructure that powers the internet economy. Work with Go, gRPC, and distributed systems.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/6",
            companyLogoUrl: "https://logo.clearbit.com/stripe.com",
            tags: ["Software Development", "Backend", "Engineering", "Go"],
            publicationDate: "2026-05-24T10:20:00",
            category: "Software Development"
        ),
        Job(
            id: 7,
            title: "UX Researcher",
            companyName: "Airbnb",
            candidateRequiredLocation: "Worldwide",
            salary: "",
            description: "<p>Lead qualitative and quantitative research to shape product strategy and improve the guest experience.</p>",
            jobType: "Contract",
            url: "https://remotive.com/remote-jobs/7",
            companyLogoUrl: "https://logo.clearbit.com/airbnb.com",
            tags: ["Design", "UX", "Research"],
            publicationDate: "2026-05-22T13:10:00",
            category: "Design"
        ),
        Job(
            id: 8,
            title: "DevOps Engineer",
            companyName: "GitLab",
            candidateRequiredLocation: "Worldwide",
            salary: "$130,000 - $170,000",
            description: "<p>Own our CI/CD pipelines and cloud infrastructure. Experience with Kubernetes and Terraform is a plus.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/8",
            companyLogoUrl: "https://logo.clearbit.com/gitlab.com",
            tags: ["Software Development", "DevOps", "Engineering"],
            publicationDate: "2026-05-20T09:50:00",
            category: "DevOps / Sysadmin"
        ),
        Job(
            id: 9,
            title: "Content Marketing Writer",
            companyName: "Buffer",
            candidateRequiredLocation: "Worldwide",
            salary: "$60,000 - $80,000",
            description: "<p>Write engaging long-form content about social media, productivity, and remote work culture.</p>",
            jobType: "Part-time",
            url: "https://remotive.com/remote-jobs/9",
            companyLogoUrl: "https://logo.clearbit.com/buffer.com",
            tags: ["Marketing", "Content", "Writing"],
            publicationDate: "2026-05-18T12:00:00",
            category: "Writing"
        ),
        Job(
            id: 10,
            title: "Full Stack Engineer",
            companyName: "Vercel",
            candidateRequiredLocation: "Worldwide",
            salary: "$135,000 - $175,000",
            description: "<p>Build the future of frontend development with Next.js. Work across the stack with TypeScript, React, and Node.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/10",
            companyLogoUrl: "https://logo.clearbit.com/vercel.com",
            tags: ["Software Development", "Full Stack", "Engineering", "React"],
            publicationDate: "2026-05-16T15:30:00",
            category: "Software Development"
        ),
        Job(
            id: 11,
            title: "Sales Development Representative",
            companyName: "Salesforce",
            candidateRequiredLocation: "USA Only",
            salary: "$50,000 - $65,000 + commission",
            description: "<p>Generate qualified pipeline by prospecting and engaging with potential customers.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/11",
            companyLogoUrl: "https://logo.clearbit.com/salesforce.com",
            tags: ["Sales", "Business Development"],
            publicationDate: "2026-05-14T08:40:00",
            category: "Sales"
        ),
        Job(
            id: 12,
            title: "Operations Coordinator",
            companyName: "Doist",
            candidateRequiredLocation: "Worldwide",
            salary: "",
            description: "<p>Keep our distributed team running smoothly by coordinating processes, tools, and logistics.</p>",
            jobType: "Full-time",
            url: "https://remotive.com/remote-jobs/12",
            companyLogoUrl: nil,
            tags: ["Operations", "Administration"],
            publicationDate: "2026-05-12T10:05:00",
            category: "All others"
        )
    ]
}
