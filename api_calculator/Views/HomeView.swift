import SwiftUI

struct HomeView: View {
    @Environment(AppViewModel.self) private var vm
    @State private var animatePulse = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    heroSection
                    statusCard
                    statsGrid
                    apiTypesSection
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Map API Calculator")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        vm.refresh()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .task {
                vm.refresh()
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "map.fill")
                .font(.system(size: 56))
                .foregroundStyle(.blue)
                .symbolEffect(.bounce, value: animatePulse)
                .onAppear { animatePulse.toggle() }

            Text("Compare Maps API Pricing")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text("Find the best provider for your use case.\nGeocoding, Routing, Tiles, and more.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    // MARK: - Status Card

    private var statusCard: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(statusColor)
                .frame(width: 12, height: 12)
                .overlay {
                    if vm.serverStatus == .online {
                        Circle()
                            .fill(statusColor.opacity(0.4))
                            .frame(width: 20, height: 20)
                            .scaleEffect(animatePulse ? 1 : 0.6)
                            .animation(.easeInOut(duration: 1).repeatForever(), value: animatePulse)
                    }
                }

            VStack(alignment: .leading, spacing: 2) {
                Text("API Server")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(vm.serverStatus.label)
                    .font(.subheadline.bold())
            }

            Spacer()

            Text("localhost:8080")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(.systemGray6))
                .clipShape(Capsule())
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var statusColor: Color {
        switch vm.serverStatus {
        case .online: return .green
        case .offline: return .red
        case .unknown: return .gray
        }
    }

    // MARK: - Stats Grid

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCard(
                icon: "building.2",
                value: "\(vm.providers.count)",
                label: "Providers",
                color: .blue
            )
            StatCard(
                icon: "cpu",
                value: "\(vm.apiTypes.count)",
                label: "API Types",
                color: .purple
            )
            StatCard(
                icon: "dollarsign.circle",
                value: "3",
                label: "Currencies",
                color: .green
            )
            StatCard(
                icon: "chart.bar.xaxis",
                value: "Live",
                label: "Pricing",
                color: .orange
            )
        }
    }

    // MARK: - API Types Tags

    private var apiTypesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Supported API Types", systemImage: "list.bullet")
                .font(.headline)

            if vm.apiTypes.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else {
                FlowLayout(items: vm.apiTypes) { apiType in
                    Text(vm.displayName(for: apiType))
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .clipShape(Capsule())
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            Text(value)
                .font(.title.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Flow Layout

struct FlowLayout<Item: Hashable, Content: View>: View {
    let items: [Item]
    let content: (Item) -> Content

    @State private var totalHeight = CGFloat.zero

    var body: some View {
        var width = CGFloat.zero
        var height = CGFloat.zero

        return GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                ForEach(items, id: \.self) { item in
                    content(item)
                        .padding([.trailing, .bottom], 6)
                        .alignmentGuide(.leading) { d in
                            if abs(width - d.width) > geometry.size.width {
                                width = 0
                                height -= d.height
                            }
                            let result = width
                            if item == items.last {
                                width = 0
                            } else {
                                width -= d.width
                            }
                            return result
                        }
                        .alignmentGuide(.top) { _ in
                            let result = height
                            if item == items.last {
                                height = 0
                            }
                            return result
                        }
                }
            }
            .background(HeightReader(height: $totalHeight))
        }
        .frame(height: totalHeight)
    }
}

struct HeightReader: View {
    @Binding var height: CGFloat

    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .onAppear { height = proxy.size.height }
                .onChange(of: proxy.size.height) { _, newValue in
                    height = newValue
                }
        }
    }
}
