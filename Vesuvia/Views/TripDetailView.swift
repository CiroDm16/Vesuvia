import SwiftUI

struct TripDetailView: View {
    let result: DepartureResult
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    private var totalDuration: Int { TripFinder.duration(result) }

    private func waitMinutes(between prev: TripLeg, and next: TripLeg) -> Int {
        let a = toMin(prev.arrivalTime)
        let d = toMin(next.departureTime)
        return d >= a ? d - a : d + 1440 - a
    }

    private func toMin(_ t: String) -> Int {
        let p = t.split(separator: ":").compactMap { Int($0) }
        return p.count >= 2 ? p[0] * 60 + p[1] : 0
    }

    var body: some View {
        NavigationStack {
            ZStack {
                (scheme == .dark ? Color.black : Color(UIColor.systemGray6))
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        summaryCard

                        ForEach(Array(result.legs.enumerated()), id: \.offset) { idx, leg in
                            if idx > 0 {
                                transferCard(from: result.legs[idx - 1], to: leg)
                            }
                            legCard(leg, index: idx, total: result.legs.count)
                        }
                    }
                    .padding()
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Dettaglio corsa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") { dismiss() }
                }
            }
            .tint(.red)
        }
    }

    // MARK: Summary

    private var summaryCard: some View {
        VStack(spacing: 14) {
            HStack {
                timeBlock(label: "Partenza", time: result.departureTime)
                Spacer()
                VStack(spacing: 4) {
                    Image(systemName: "arrow.right").foregroundStyle(.red)
                    Text("\(totalDuration) min")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                timeBlock(label: "Arrivo", time: result.arrivalTime, trailing: true)
            }

            if result.isTransfer {
                Divider()
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.swap").foregroundStyle(.orange)
                    Text("\(result.transferCount) cambio\(result.transferCount > 1 ? "i" : "")")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    Spacer()
                }
            }
        }
        .padding(20)
        .glassEffect(in: .rect(cornerRadius: 28))
    }

    private func timeBlock(label: LocalizedStringKey, time: String, trailing: Bool = false) -> some View {
        VStack(alignment: trailing ? .trailing : .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(String(time.prefix(5)))
                .font(.system(size: 32, weight: .bold, design: .rounded))
        }
    }

    // MARK: Transfer

    private func transferCard(from prev: TripLeg, to next: TripLeg) -> some View {
        VStack(spacing: 6) {
            Image(systemName: "arrow.down").foregroundStyle(.orange).font(.title3)
            Text("Cambio a \(prev.toStop.name)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
                .multilineTextAlignment(.center)
            Text("Attesa \(waitMinutes(between: prev, and: next)) min")
                .font(.caption).foregroundStyle(.secondary)
            Image(systemName: "arrow.down").foregroundStyle(.orange).font(.title3)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .glassEffect(in: .rect(cornerRadius: 20))
    }

    // MARK: Leg

    private func legCard(_ leg: TripLeg, index: Int, total: Int) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "tram.fill").foregroundStyle(.red)
                Text(leg.headsign.isEmpty ? "Circumvesuviana" : leg.headsign)
                    .font(.headline).foregroundStyle(.red)
                    .lineLimit(1)
                Spacer()
                if total > 1 {
                    Text("Corsa \(index + 1)/\(total)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            ZStack(alignment: .topLeading) {
                if leg.stops.count > 1 {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                        .padding(.vertical, 5)
                        .padding(.leading, 5)
                }

                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(leg.stops.enumerated()), id: \.offset) { i, stop in
                        stopRow(stop,
                                isFirst: i == 0,
                                isLast: i == leg.stops.count - 1)
                            .padding(.bottom, i < leg.stops.count - 1 ? 14 : 0)
                    }
                }
            }
        }
        .padding(16)
        .glassEffect(in: .rect(cornerRadius: 24))
    }

    private func stopRow(_ stop: LegStop, isFirst: Bool, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(isFirst || isLast ? Color.red : Color(UIColor.systemBackground))
                .frame(width: 12, height: 12)
                .overlay(
                    Circle().stroke(isFirst || isLast ? Color.red : Color.gray.opacity(0.6),
                                    lineWidth: isFirst || isLast ? 0 : 2)
                )
                .padding(.top, 3)

            VStack(alignment: .leading, spacing: 2) {
                Text(stop.stopName)
                    .font(.subheadline.weight(isFirst || isLast ? .semibold : .regular))
                if isFirst {
                    Text("Partenza \(String(stop.departure.prefix(5)))")
                        .font(.caption.monospacedDigit()).foregroundStyle(.red)
                } else if isLast {
                    Text("Arrivo \(String(stop.arrival.prefix(5)))")
                        .font(.caption.monospacedDigit()).foregroundStyle(.red)
                } else {
                    Text(String(stop.arrival.prefix(5)))
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }
}
