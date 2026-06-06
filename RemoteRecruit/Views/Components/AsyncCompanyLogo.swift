// RemoteRecruit/Views/Components/AsyncCompanyLogo.swift

import SwiftUI

/// Loads a company logo asynchronously, showing a shimmering placeholder while
/// loading and a monogram tile when no image is available.
struct AsyncCompanyLogo: View {
    let url: String?
    var size: CGFloat = 48
    var monogram: String = "?"

    private var cornerRadius: CGFloat { size * 0.22 }

    var body: some View {
        Group {
            if let urlString = url?.trimmingCharacters(in: .whitespacesAndNewlines),
               !urlString.isEmpty,
               let imageURL = URL(string: urlString) {
                AsyncImage(url: imageURL, transaction: Transaction(animation: .easeInOut)) { phase in
                    switch phase {
                    case .empty:
                        placeholder.shimmer()
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .padding(size * 0.12)
                            .background(Color(.systemBackground))
                    case .failure:
                        monogramTile
                    @unknown default:
                        monogramTile
                    }
                }
            } else {
                monogramTile
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color(.separator).opacity(0.5), lineWidth: 0.5)
        )
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color(.tertiarySystemFill))
    }

    private var monogramTile: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color.accentColor.opacity(0.15))
            .overlay(
                Text(monogram)
                    .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.accentColor)
            )
    }
}

// MARK: - Shimmer effect

private struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { proxy in
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.55), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: proxy.size.width * 1.5)
                    .offset(x: phase * proxy.size.width * 1.5)
                    .blendMode(.plusLighter)
                }
            )
            .clipped()
            .onAppear {
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                    phase = 1.5
                }
            }
    }
}

extension View {
    /// Applies an animated shimmer overlay, typically over a loading placeholder.
    func shimmer() -> some View {
        modifier(ShimmerModifier())
    }
}

#Preview {
    HStack(spacing: 16) {
        AsyncCompanyLogo(url: nil, size: 56, monogram: "S")
        AsyncCompanyLogo(url: "https://logo.clearbit.com/spotify.com", size: 56, monogram: "S")
    }
    .padding()
}
