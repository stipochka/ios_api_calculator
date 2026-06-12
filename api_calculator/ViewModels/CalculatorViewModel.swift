import Foundation
import Observation

@Observable
final class CalculatorViewModel {
    // Form state
    var selectedAPIs: Set<String> = []
    var apiCounts: [String: String] = [:]
    var disableNewCustomerCredit = false
    var disableFreeTier = false
    var currency: Currency = .usd
    var originsCount: String = "5"
    var destinationsCount: String = "5"

    // Result state
    var calculationResponse: CalculationResponse? = nil
    var isCalculating = false
    var errorMessage: String? = nil

    var isDistanceMatrixSelected: Bool {
        selectedAPIs.contains("distance_matrix")
    }

    var totalMatrixElements: Int {
        let origins = Int(originsCount) ?? 0
        let destinations = Int(destinationsCount) ?? 0
        let requests = Int(apiCounts["distance_matrix"] ?? "0") ?? 0
        return origins * destinations * requests
    }

    var hasValidSelection: Bool {
        selectedAPIs.contains(where: { key in
            let count = Int(apiCounts[key] ?? "0") ?? 0
            return count > 0
        })
    }

    // MARK: - Toggle API (closure-based callback for side effects)

    func toggleAPI(_ apiType: String, onToggled: ((Bool) -> Void)? = nil) {
        if selectedAPIs.contains(apiType) {
            selectedAPIs.remove(apiType)
            apiCounts[apiType] = nil
            onToggled?(false)
        } else {
            selectedAPIs.insert(apiType)
            if apiCounts[apiType] == nil {
                apiCounts[apiType] = "1000"
            }
            onToggled?(true)
        }
    }

    // MARK: - Calculate

    func calculate(apiTypes: [String]) async {
        var apiRequests: [String: Int] = [:]

        for apiType in apiTypes where selectedAPIs.contains(apiType) {
            let count = Int(apiCounts[apiType] ?? "0") ?? 0
            if count > 0 {
                apiRequests[apiType] = count
            }
        }

        guard !apiRequests.isEmpty else {
            errorMessage = "Select at least one API and enter request count"
            return
        }

        var matrixParams: MatrixParams? = nil
        if apiRequests["distance_matrix"] != nil {
            let origins = Int(originsCount) ?? 0
            let destinations = Int(destinationsCount) ?? 0
            guard origins > 0 && destinations > 0 else {
                errorMessage = "Distance Matrix requires Origins and Destinations > 0"
                return
            }
            matrixParams = MatrixParams(originsCount: origins, destinationsCount: destinations)
        }

        isCalculating = true
        errorMessage = nil

        let request = CalculationRequest(
            apiRequests: apiRequests,
            disableNewCustomerCredit: disableNewCustomerCredit,
            disableFreeTier: disableFreeTier,
            currency: currency.rawValue,
            matrixParams: matrixParams
        )

        do {
            calculationResponse = try await APIService.shared.calculate(request: request)
        } catch {
            errorMessage = error.localizedDescription
        }

        isCalculating = false
    }

    func reset() {
        selectedAPIs = []
        apiCounts = [:]
        calculationResponse = nil
        errorMessage = nil
        disableNewCustomerCredit = false
        disableFreeTier = false
        currency = .usd
    }
}
