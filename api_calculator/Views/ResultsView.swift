import SwiftUI

struct ResultsView: View {
    let response: CalculationResponse
    let apiDescriptions: [String: APITypeDescription]

    @State private var expandedProvider: String? = nil
    @State private var showShareSheet = false
    @Environment(\.dismiss) private var dismiss

    private var displayCurrency: String { response.currency }
    private var showExchangeRate: Bool {
        response.currency != "USD" && response.exchangeRate != 0
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                summaryHeader
                exchangeRateInfo
                resultsList
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Results")
        .navigationBarTitleDisplayMode(.large)
        .navigationBarBackButtonHidden(false)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showShareSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(text: buildShareText())
        }
    }

    // MARK: - Summary Header

    private var summaryHeader: some View {
        VStack(spacing: 12) {
            if let best = response.results.first {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("Best Value", systemImage: "trophy.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)

                        Text(best.name)
                            .font(.title2.bold())

                        Text(costForResult(best).formatted(as: displayCurrency) + " / month")
                            .font(.title3)
                            .foregroundStyle(.green)
                    }

                    Spacer()

                    ZStack {
                        Circle()
                            .fill(Color.yellow.opacity(0.15))
                            .frame(width: 60, height: 60)
                        Image(systemName: "trophy.fill")
                            .font(.title2)
                            .foregroundStyle(.yellow)
                    }
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.yellow.opacity(0.3), lineWidth: 1.5)
                )
            }

            // Comparison bar
            if response.results.count > 1 {
                comparisonBar
            }
        }
    }

    // MARK: - Comparison Bar

    private var comparisonBar: some View {
        let maxCost = response.results.map { costForResult($0) }.max() ?? 1
        return VStack(alignment: .leading, spacing: 8) {
            Text("Cost Comparison")
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            ForEach(response.results) { result in
                let cost = costForResult(result)
                let fraction = maxCost > 0 ? cost / maxCost : 0
                HStack(spacing: 8) {
                    Text(result.name)
                        .font(.caption)
                        .frame(width: 100, alignment: .leading)
                        .lineLimit(1)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(.systemGray5))

                            RoundedRectangle(cornerRadius: 4)
                                .fill(result.provider == response.bestValue ? Color.green : Color.blue)
                                .frame(width: geo.size.width * fraction)
                        }
                    }
                    .frame(height: 8)

                    Text(cost.formatted(as: displayCurrency))
                        .font(.caption.monospacedDigit())
                        .frame(width: 70, alignment: .trailing)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Exchange Rate

    @ViewBuilder
    private var exchangeRateInfo: some View {
        if showExchangeRate {
            HStack {
                Image(systemName: "arrow.left.arrow.right.circle")
                    .foregroundStyle(.orange)
                Text("1 USD = \(String(format: "%.4f", response.exchangeRate)) \(displayCurrency)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 4)
        }
    }

    // MARK: - Results List

    private var resultsList: some View {
        VStack(spacing: 12) {
            ForEach(Array(response.results.enumerated()), id: \.element.id) { index, result in
                ResultCard(
                    result: result,
                    index: index,
                    currency: displayCurrency,
                    isBest: result.provider == response.bestValue,
                    apiDescriptions: apiDescriptions,
                    isExpanded: expandedProvider == result.provider,
                    onTap: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            expandedProvider = expandedProvider == result.provider ? nil : result.provider
                        }
                    }
                )
            }
        }
    }

    // MARK: - Helpers

    private func costForResult(_ result: CalculationResult) -> Double {
        displayCurrency != "USD" && result.convertedCost > 0 ? result.convertedCost : result.cost
    }

    private func buildShareText() -> String {
        var lines = ["Map API Cost Comparison\n"]
        for (i, result) in response.results.enumerated() {
            let cost = costForResult(result)
            let marker = i == 0 ? "🥇 " : "\(i + 1). "
            lines.append("\(marker)\(result.name): \(cost.formatted(as: displayCurrency))/mo")
        }
        lines.append("\nCalculated with Map API Calculator")
        return lines.joined(separator: "\n")
    }
}

// MARK: - Result Card

struct ResultCard: View {
    let result: CalculationResult
    let index: Int
    let currency: String
    let isBest: Bool
    let apiDescriptions: [String: APITypeDescription]
    let isExpanded: Bool
    let onTap: () -> Void

    private var displayCost: Double {
        currency != "USD" && result.convertedCost > 0 ? result.convertedCost : result.cost
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Main row
            Button(action: onTap) {
                HStack(spacing: 12) {
                    // Rank badge
                    ZStack {
                        Circle()
                            .fill(rankColor.opacity(0.15))
                            .frame(width: 36, height: 36)
                        if isBest {
                            Image(systemName: "star.fill")
                                .font(.caption)
                                .foregroundStyle(rankColor)
                        } else {
                            Text("\(index + 1)")
                                .font(.callout.bold())
                                .foregroundStyle(rankColor)
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(result.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        if let notes = result.notes, !notes.isEmpty {
                            Text(notes)
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(displayCost.formatted(as: currency))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(isBest ? .green : .primary)
                        Text("per month")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding()
            }
            .buttonStyle(.plain)

            // Breakdown
            if isExpanded {
                Divider().padding(.horizontal)

                breakdownSection
                    .transition(.opacity.combined(with: .move(edge: .top)))

                // Link
                Link(destination: URL(string: result.url)!) {
                    HStack {
                        Image(systemName: "arrow.up.right.square")
                        Text("View Pricing Page")
                        Spacer()
                    }
                    .font(.caption)
                    .foregroundStyle(.blue)
                    .padding(.horizontal)
                    .padding(.bottom, 12)
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isBest ? Color.green.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
    }

    // MARK: - Breakdown

    private var breakdownSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Cost Breakdown")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(.horizontal)
                .padding(.top, 12)
                .padding(.bottom, 6)

            ForEach(result.breakdown.sorted(by: { $0.key < $1.key }), id: \.key) { apiType, breakdown in
                let breakdownCost = currency != "USD" ? breakdown.convertedCost : breakdown.cost
                let name = breakdown.displayName ?? apiDescriptions[apiType]?.name ?? apiType

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name)
                            .font(.caption)
                        HStack(spacing: 4) {
                            Text("\(breakdown.requests.formatted()) req")
                                .foregroundStyle(.secondary)
                            if breakdown.freeTier > 0 {
                                Text("(\(breakdown.freeTier.formatted()) free)")
                                    .foregroundStyle(.green)
                            }
                        }
                        .font(.caption2)
                    }
                    Spacer()
                    Text(breakdownCost.formatted(as: currency))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(breakdownCost == 0 ? .green : .primary)
                }
                .padding(.horizontal)
                .padding(.vertical, 6)

                if apiType != result.breakdown.sorted(by: { $0.key < $1.key }).last?.key {
                    Divider().padding(.leading)
                }
            }

            Divider().padding(.horizontal)

            HStack {
                Text("Total")
                    .font(.subheadline.bold())
                Spacer()
                Text(displayCost.formatted(as: currency))
                    .font(.subheadline.bold().monospacedDigit())
                    .foregroundStyle(isBest ? .green : .primary)
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
    }

    private var rankColor: Color {
        switch index {
        case 0: return .yellow
        case 1: return .gray
        case 2: return .orange
        default: return .blue
        }
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let text: String

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [text], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
