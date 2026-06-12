import Foundation

// MARK: - Health

struct HealthResponse: Codable {
    let status: String
}

// MARK: - Providers

struct ProviderInfo: Codable, Identifiable {
    let id: String
    let name: String
    let url: String
    let apis: [String]
}

struct APITypeDescription: Codable {
    let name: String
    let description: String
}

struct ProvidersResponse: Codable {
    let providers: [ProviderInfo]
    let apiTypes: [String]
    let apiDescriptions: [String: APITypeDescription]

    enum CodingKeys: String, CodingKey {
        case providers
        case apiTypes = "api_types"
        case apiDescriptions = "api_descriptions"
    }
}

// MARK: - Calculation Request

struct MatrixParams: Codable {
    let originsCount: Int
    let destinationsCount: Int

    enum CodingKeys: String, CodingKey {
        case originsCount = "origins_count"
        case destinationsCount = "destinations_count"
    }
}

struct CalculationRequest: Codable {
    let apiRequests: [String: Int]
    let disableNewCustomerCredit: Bool
    let disableFreeTier: Bool
    let currency: String
    let matrixParams: MatrixParams?

    enum CodingKeys: String, CodingKey {
        case apiRequests = "api_requests"
        case disableNewCustomerCredit = "disable_new_customer_credit"
        case disableFreeTier = "disable_free_tier"
        case currency
        case matrixParams = "matrix_params"
    }
}

// MARK: - Calculation Response

struct APICostBreakdown: Codable, Equatable {
    let requests: Int
    let displayName: String?
    let unitPrice: Double
    let freeTier: Int
    let billedRequests: Int
    let cost: Double
    let convertedCost: Double

    enum CodingKeys: String, CodingKey {
        case requests
        case displayName = "display_name"
        case unitPrice = "unit_price"
        case freeTier = "free_tier"
        case billedRequests = "billed_requests"
        case cost
        case convertedCost = "converted_cost"
    }
}

struct CalculationResult: Codable, Identifiable, Equatable {
    var id: String { provider }
    let provider: String
    let name: String
    let url: String
    let cost: Double
    let perRequest: Double
    let convertedCost: Double
    let breakdown: [String: APICostBreakdown]
    let notes: String?

    enum CodingKeys: String, CodingKey {
        case provider, name, url, cost, notes
        case perRequest = "per_request"
        case convertedCost = "converted_cost"
        case breakdown
    }
}

struct CalculationResponse: Codable, Equatable {
    let results: [CalculationResult]
    let bestValue: String
    let totalCost: Double
    let baseCurrency: String
    let currency: String
    let exchangeRate: Double
    let convertedCost: Double

    enum CodingKeys: String, CodingKey {
        case results
        case bestValue = "best_value"
        case totalCost = "total_cost"
        case baseCurrency = "base_currency"
        case currency
        case exchangeRate = "exchange_rate"
        case convertedCost = "converted_cost"
    }
}

// MARK: - Currency

enum Currency: String, CaseIterable, Identifiable {
    case usd = "USD"
    case rub = "RUB"
    case eur = "EUR"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .usd: return "$"
        case .rub: return "₽"
        case .eur: return "€"
        }
    }

    var flag: String {
        switch self {
        case .usd: return "🇺🇸"
        case .rub: return "🇷🇺"
        case .eur: return "🇪🇺"
        }
    }
}

// MARK: - Helpers

extension Double {
    func formatted(as currency: String) -> String {
        let formatter = NumberFormatter()
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.numberStyle = .decimal

        let value = formatter.string(from: NSNumber(value: self)) ?? String(format: "%.2f", self)

        switch currency {
        case "RUB": return "₽\(value)"
        case "EUR": return "€\(value)"
        default: return "$\(value)"
        }
    }
}
