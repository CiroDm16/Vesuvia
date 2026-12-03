import SwiftUI

struct DepartureRow: View {
    let result: DepartureResult

    var body: some View {
        VStack(spacing: 12) {
            Text(result.displayHeadsign)
                .font(.title3.bold())
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)

            if result.isTransfer {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.swap").font(.caption)
                    Text(result.transferLabel).font(.caption.weight(.medium)).lineLimit(1)
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .foregroundStyle(.orange)
                .background(Color.orange.opacity(0.15))
                .clipShape(Capsule())
            }

            HStack(spacing: 12) {
                Text(String(result.departureTime.prefix(5)))
                    .font(.system(size: 40, weight: .bold, design: .rounded))

                Image(systemName: "arrow.right")
                    .font(.title2).foregroundStyle(.red)
                    .padding(.horizontal, 4)

                Text(String(result.arrivalTime.prefix(5)))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
            }

            HStack(spacing: 10) {
                Text("\(TripFinder.duration(result)) min")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Color.gray.opacity(0.15))
                    .clipShape(Capsule())

                Image(systemName: "info.circle")
                    .font(.caption).foregroundStyle(.secondary.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24).padding(.horizontal, 16)
        .glassEffect(in: .rect(cornerRadius: 40))
        .overlay {
            RoundedRectangle(cornerRadius: 40)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.7), .clear, .white.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        }
        .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 8)
    }
}
