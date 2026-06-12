import SwiftUI

struct ProviderDetailView: View {
    let provider: ProviderInfo
    let apiDescriptions: [String: APITypeDescription]

    @Environment(\.dismiss) private var dismiss
    @State private var expandedAPI: String? = nil

    var body: some View {
        NavigationStack {
            List {
                // Header section
                Section {
                    headerContent
                }

                // APIs section
                Section {
                    ForEach(provider.apis, id: \.self) { apiType in
                        APIDetailRow(
                            apiType: apiType,
                            description: apiDescriptions[apiType],
                            isExpanded: expandedAPI == apiType,
                            onTap: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    expandedAPI = expandedAPI == apiType ? nil : apiType
                                }
                            }
                        )
                    }
                } header: {
                    Label("Supported APIs (\(provider.apis.count))", systemImage: "cpu")
                }

                // Link section
                Section {
                    Link(destination: URL(string: provider.url)!) {
                        HStack {
                            Label("View Official Pricing", systemImage: "arrow.up.right.square")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(provider.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: - Header

    private var headerContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.blue.opacity(0.1))
                        .frame(width: 64, height: 64)
                    Image(systemName: providerIcon)
                        .font(.title)
                        .foregroundStyle(.blue)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(provider.name)
                        .font(.title3.bold())
                    Text(provider.url)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            HStack(spacing: 20) {
                Badge(value: "\(provider.apis.count)", label: "APIs", color: .blue)
            }
        }
        .padding(.vertical, 8)
    }

    private var providerIcon: String {
        switch provider.id {
        case "google_maps": return "g.circle.fill"
        case "mapbox": return "map.circle.fill"
        case "yandex": return "y.circle.fill"
        default: return "building.2.fill"
        }
    }
}

// MARK: - API Detail Row

struct APIDetailRow: View {
    let apiType: String
    let description: APITypeDescription?
    let isExpanded: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onTap) {
                HStack {
                    Image(systemName: apiIcon)
                        .foregroundStyle(.blue)
                        .frame(width: 24)

                    Text(description?.name ?? apiType)
                        .font(.subheadline)
                        .foregroundStyle(.primary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)

            if isExpanded, let desc = description?.description {
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
                    .padding(.leading, 32)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var apiIcon: String {
        switch apiType {
        case "geocoding": return "location.magnifyingglass"
        case "routing": return "arrow.triangle.turn.up.right.diamond"
        case "map_tiles_raster": return "map"
        case "map_tiles_vector_2d": return "square.grid.2x2"
        case "map_tiles_vector_3d": return "cube"
        case "static_maps": return "photo"
        case "dynamic_maps": return "hand.point.up.left"
        case "static_street_view": return "camera.viewfinder"
        case "distance_matrix": return "grid"
        case "elevation": return "mountain.2"
        case "aerial_view": return "airplane"
        default: return "circle.grid.cross"
        }
    }
}

// MARK: - Badge

struct Badge: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 50)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
