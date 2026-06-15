import SwiftUI

struct ProgressBar: View {
    let completedCount: Int
    let totalCount: Int
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("\(completedCount)/\(totalCount) \(label)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(OnyxPalette.secondaryText)

                Spacer()

                if progress == 1.0 && totalCount > 0 {
                    Label("Clear", systemImage: "sparkles")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(OnyxPalette.primary)
                }
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(OnyxPalette.surfaceHighest)
                        .frame(height: 4)

                    RoundedRectangle(cornerRadius: 3)
                        .fill(OnyxPalette.primary)
                        .frame(width: max(4, geometry.size.width * progress), height: 4)
                        .shadow(color: OnyxPalette.primary.opacity(0.4), radius: 4, y: 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.7), value: progress)
                }
            }
            .frame(height: 4)
        }
    }

    private var progress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }
}
