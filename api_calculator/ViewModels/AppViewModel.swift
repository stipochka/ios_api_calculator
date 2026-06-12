import Foundation
import Observation

@Observable
final class AppViewModel {
    var providers: [ProviderInfo] = []
    var apiTypes: [String] = []
    var apiDescriptions: [String: APITypeDescription] = [:]
    var serverStatus: ServerStatus = .unknown
    var isLoading = false
    var errorMessage: String? = nil

    enum ServerStatus {
        case unknown, online, offline

        var label: String {
            switch self {
            case .unknown: return "Checking..."
            case .online: return "Online"
            case .offline: return "Offline"
            }
        }

        var color: String {
            switch self {
            case .unknown: return "gray"
            case .online: return "green"
            case .offline: return "red"
            }
        }
    }

    // MARK: - Actions (use closures for completion handlers)

    func checkHealth(onComplete: ((Bool) -> Void)? = nil) {
        Task {
            do {
                let health = try await APIService.shared.checkHealth()
                await MainActor.run {
                    self.serverStatus = health.status == "ok" ? .online : .offline
                    onComplete?(health.status == "ok")
                }
            } catch {
                await MainActor.run {
                    self.serverStatus = .offline
                    onComplete?(false)
                }
            }
        }
    }

    func loadProviders(onComplete: (() -> Void)? = nil) {
        Task {
            await MainActor.run { self.isLoading = true }
            do {
                let response = try await APIService.shared.fetchProviders()
                await MainActor.run {
                    self.providers = response.providers
                    self.apiTypes = response.apiTypes
                    self.apiDescriptions = response.apiDescriptions
                    self.isLoading = false
                    onComplete?()
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    func refresh() {
        checkHealth()
        loadProviders()
    }

    func displayName(for apiType: String) -> String {
        apiDescriptions[apiType]?.name ?? apiType
            .replacingOccurrences(of: "_", with: " ")
            .capitalized
    }

    func description(for apiType: String) -> String {
        apiDescriptions[apiType]?.description ?? ""
    }
}
