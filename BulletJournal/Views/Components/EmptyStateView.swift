import SwiftUI

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(OnyxPalette.primary.opacity(0.08))
                    .frame(width: 120, height: 120)

                Image(systemName: "checklist")
                    .font(.system(size: 36))
                    .foregroundStyle(OnyxPalette.primary.opacity(0.5))
            }

            VStack(spacing: 6) {
                Text("No tasks yet")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(OnyxPalette.onSurface)

                Text("Type below to add your first task.")
                    .font(.system(size: 15))
                    .foregroundStyle(OnyxPalette.secondaryText)
            }

            Spacer()
        }
    }
}
