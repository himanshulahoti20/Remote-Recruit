// RemoteRecruit/Views/Components/TagPill.swift

import SwiftUI

/// A small capsule label used for tags, job type, and salary badges.
struct TagPill: View {
    let text: String
    var color: Color = .accentColor

    var body: some View {
        Text(text)
            .font(.caption.weight(.medium))
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(color)
            .background(
                Capsule().fill(color.opacity(0.15))
            )
            .accessibilityLabel(Text(text))
    }
}

#Preview {
    HStack {
        TagPill(text: "Swift")
        TagPill(text: "Full-time", color: .green)
        TagPill(text: "$120k - $160k", color: .orange)
    }
    .padding()
}
