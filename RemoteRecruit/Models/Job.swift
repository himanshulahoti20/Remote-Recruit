// RemoteRecruit/Models/Job.swift

import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// Domain model representing a single remote job posting.
///
/// `Job` decodes directly from the Remotive API payload. The API uses
/// `snake_case` keys and occasionally returns `null` for optional fields, so a
/// custom `init(from:)` maps the keys via `CodingKeys` and provides safe
/// defaults (never crashing on missing/`null` values).
struct Job: Identifiable, Codable, Equatable, Hashable {
    let id: Int
    let title: String
    let companyName: String
    let candidateRequiredLocation: String
    /// Empty string when the API returns `null`.
    let salary: String
    /// Raw HTML from the API — use `plainDescription` for display text.
    let description: String
    let jobType: String
    let url: String
    let companyLogoUrl: String?
    let tags: [String]
    let publicationDate: String
    /// Canonical Remotive category, e.g. "Software Development", "Design", "Sales".
    let category: String

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case salary
        case description
        case url
        case tags
        case category
        case companyName = "company_name"
        case candidateRequiredLocation = "candidate_required_location"
        case jobType = "job_type"
        case companyLogoUrl = "company_logo_url"
        case publicationDate = "publication_date"
    }

    // MARK: - Memberwise init (mocks, previews, tests)

    init(
        id: Int,
        title: String,
        companyName: String,
        candidateRequiredLocation: String,
        salary: String,
        description: String,
        jobType: String,
        url: String,
        companyLogoUrl: String?,
        tags: [String],
        publicationDate: String,
        category: String = ""
    ) {
        self.id = id
        self.title = title
        self.companyName = companyName
        self.candidateRequiredLocation = candidateRequiredLocation
        self.salary = salary
        self.description = description
        self.jobType = jobType
        self.url = url
        self.companyLogoUrl = companyLogoUrl
        self.tags = tags
        self.publicationDate = publicationDate
        self.category = category
    }

    // MARK: - Resilient decoding

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        companyName = try container.decodeIfPresent(String.self, forKey: .companyName) ?? ""
        candidateRequiredLocation = try container.decodeIfPresent(String.self, forKey: .candidateRequiredLocation) ?? ""
        salary = try container.decodeIfPresent(String.self, forKey: .salary) ?? ""
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        jobType = try container.decodeIfPresent(String.self, forKey: .jobType) ?? ""
        url = try container.decodeIfPresent(String.self, forKey: .url) ?? ""
        companyLogoUrl = try container.decodeIfPresent(String.self, forKey: .companyLogoUrl)
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        publicationDate = try container.decodeIfPresent(String.self, forKey: .publicationDate) ?? ""
        category = try container.decodeIfPresent(String.self, forKey: .category) ?? ""
    }

    // MARK: - Computed display helpers

    /// Human-friendly salary, falling back to a sensible placeholder.
    var salaryDisplay: String {
        let trimmed = salary.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Not specified" : trimmed
    }

    /// Location text, defaulting to "Remote" when the API omits it.
    var locationDisplay: String {
        let trimmed = candidateRequiredLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Remote" : trimmed
    }

    /// HTML description converted to plain, readable text.
    var plainDescription: String {
        HTMLConverter.plainText(from: description)
    }

    /// Single uppercase character used for the logo placeholder monogram.
    var monogram: String {
        let trimmed = companyName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "?" }
        return String(first).uppercased()
    }

    /// `publicationDate` formatted as e.g. "Jun 6, 2026". Falls back to the raw
    /// string if it cannot be parsed.
    var formattedPublicationDate: String {
        guard let date = Self.parseDate(publicationDate) else {
            return publicationDate.isEmpty ? "Unknown" : publicationDate
        }
        return Self.displayFormatter.string(from: date)
    }

    private static let displayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM d, yyyy"
        return formatter
    }()

    private static func parseDate(_ raw: String) -> Date? {
        guard !raw.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: raw) { return date }

        // Remotive sometimes returns timestamps without a timezone designator.
        let fallback = DateFormatter()
        fallback.locale = Locale(identifier: "en_US_POSIX")
        fallback.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return fallback.date(from: raw)
    }
}

/// Converts raw HTML into displayable text/attributed text.
///
/// `NSAttributedString` HTML parsing must run on the main thread, so
/// `plainText(from:)` uses it only when already on the main thread and otherwise
/// falls back to a fast, thread-safe regex strip (used by tests and previews).
enum HTMLConverter {
    /// Fast, synchronous, thread-safe HTML→plain-text conversion.
    ///
    /// This deliberately uses the regex path rather than `NSAttributedString`'s
    /// HTML parser: that parser spins a nested WebKit run loop, which is unsafe
    /// to call during a SwiftUI view update (it triggers "setting value during
    /// update" crashes). Rich HTML rendering is done separately via
    /// `attributedString(from:)`, invoked off the update cycle (e.g. in `.task`).
    static func plainText(from html: String) -> String {
        let trimmed = html.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        return strippedByRegex(trimmed)
    }

    /// Parses HTML into an `NSAttributedString`. Must be invoked on the main
    /// thread and **never during a SwiftUI update** (it spins a WebKit run loop).
    static func attributedString(from html: String) -> NSAttributedString? {
        let normalized = normalizeMarkdown(html)
        guard let data = normalized.data(using: .utf8) else { return nil }
        let options: [NSAttributedString.DocumentReadingOptionKey: Any] = [
            .documentType: NSAttributedString.DocumentType.html,
            .characterEncoding: String.Encoding.utf8.rawValue
        ]
        return try? NSAttributedString(data: data, options: options, documentAttributes: nil)
    }

    /// Remotive descriptions mix HTML with Markdown emphasis markers (`**bold**`).
    /// The HTML parser doesn't understand Markdown, so convert paired `**…**`
    /// into `<strong>…</strong>` and drop any leftover/unbalanced markers.
    static func normalizeMarkdown(_ text: String) -> String {
        var output = text.replacingOccurrences(
            of: "\\*\\*(.+?)\\*\\*",
            with: "<strong>$1</strong>",
            options: .regularExpression
        )
        output = output.replacingOccurrences(of: "**", with: "")
        return output
    }

    /// Thread-safe HTML stripping used off the main thread.
    static func strippedByRegex(_ html: String) -> String {
        var output = normalizeMarkdown(html)
        // Replace common block-level tags with line breaks for readability.
        for tag in ["<br>", "<br/>", "<br />", "</p>", "</li>", "</div>"] {
            output = output.replacingOccurrences(of: tag, with: "\n", options: .caseInsensitive)
        }
        // Strip all remaining tags.
        output = output.replacingOccurrences(
            of: "<[^>]+>",
            with: "",
            options: .regularExpression
        )
        // Decode a handful of frequently seen HTML entities.
        let entities: [String: String] = [
            "&amp;": "&",
            "&lt;": "<",
            "&gt;": ">",
            "&quot;": "\"",
            "&#39;": "'",
            "&apos;": "'",
            "&nbsp;": " "
        ]
        for (entity, replacement) in entities {
            output = output.replacingOccurrences(of: entity, with: replacement)
        }
        // Collapse runs of blank lines / whitespace.
        output = output.replacingOccurrences(
            of: "\n{3,}",
            with: "\n\n",
            options: .regularExpression
        )
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
