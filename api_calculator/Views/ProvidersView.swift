import SwiftUI

struct ProvidersView: View {
    @Environment(AppViewModel.self) private var vm
    @State private var selectedProvider: ProviderInfo? = nil
    @State private var searchText = ""

    private var filteredProviders: [ProviderInfo] {
        guard !searchText.isEmpty else { return vm.providers }
        return vm.providers.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if vm.isLoading && vm.providers.isEmpty {
                    loadingView
                } else if vm.providers.isEmpty {
                    emptyView
                } else {
                    providerList
                }
            }
            .navigationTitle("Providers")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search providers")
            .sheet(item: $selectedProvider) { provider in
                ProviderDetailView(
                    provider: provider,
                    apiDescriptions: vm.apiDescriptions
                )
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if vm.isLoading {
                        ProgressView()
                    }
                }
            }
        }
    }

    // MARK: - List

    private var providerList: some View {
        List(filteredProviders) { provider in
            ProviderRow(provider: provider, apiDescriptions: vm.apiDescriptions)
                .contentShape(Rectangle())
                .onTapGesture {
                    selectedProvider = provider
                }
                .listRowBackground(Color(.secondarySystemGroupedBackground))
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - Empty / Loading

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Loading providers...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        ContentUnavailableView(
            "No Providers",
            systemImage: "building.2.slash",
            description: Text("Make sure the API server is running")
        )
    }
}

// MARK: - Provider Row

struct ProviderRow: View {
    let provider: ProviderInfo
    let apiDescriptions: [String: APITypeDescription]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(provider.name)
                        .font(.headline)
                    Text(provider.url)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            HStack(spacing: 4) {
                Image(systemName: "cpu")
                    .font(.caption2)
                    .foregroundStyle(.blue)
                Text("\(provider.apis.count) APIs supported")
                    .font(.caption)
                    .foregroundStyle(.blue)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(provider.apis.prefix(5), id: \.self) { api in
                        let name = apiDescriptions[api]?.name ?? api
                        Text(name)
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.blue.opacity(0.08))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                    if provider.apis.count > 5 {
                        Text("+\(provider.apis.count - 5) more")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
