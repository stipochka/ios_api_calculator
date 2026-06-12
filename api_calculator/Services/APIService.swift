import Foundation

// MARK: - Errors

enum APIError: LocalizedError {
    case invalidURL
    case serverError(Int, String)
    case decodingError(String)
    case noConnection

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL"
        case .serverError(let code, let message):
            return "Server error \(code): \(message)"
        case .decodingError(let detail):
            return "Failed to parse response: \(detail)"
        case .noConnection:
            return "Cannot connect to server. Make sure the API is running on localhost:8080"
        }
    }
}

// MARK: - Service

final class APIService {
    static let shared = APIService()

    private let baseURL = "http://141.105.70.150:8080"
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        session = URLSession(configuration: config)
    }

    // MARK: - Health Check

    func checkHealth() async throws -> HealthResponse {
        let data = try await get(path: "/health")
        return try decode(data, as: HealthResponse.self)
    }

    // MARK: - Providers

    func fetchProviders() async throws -> ProvidersResponse {
        let data = try await get(path: "/providers")
        return try decode(data, as: ProvidersResponse.self)
    }

    // MARK: - Calculate

    func calculate(request: CalculationRequest) async throws -> CalculationResponse {
        let body = try JSONEncoder().encode(request)
        let data = try await post(path: "/calculate", body: body)
        return try decode(data, as: CalculationResponse.self)
    }

    // MARK: - Private helpers

    private func get(path: String) async throws -> Data {
        guard let url = URL(string: baseURL + path) else {
            throw APIError.invalidURL
        }
        let (data, response) = try await session.data(from: url)
        try validateResponse(response, data: data)
        return data
    }

    private func post(path: String, body: Data) async throws -> Data {
        guard let url = URL(string: baseURL + path) else {
            throw APIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        let (data, response) = try await session.data(for: request)
        try validateResponse(response, data: data)
        return data
    }

    private func validateResponse(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw APIError.serverError(http.statusCode, body)
        }
    }

    private func decode<T: Decodable>(_ data: Data, as type: T.Type) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }
}
