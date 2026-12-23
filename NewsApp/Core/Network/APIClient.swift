import Foundation

protocol APIClientProtocol: Sendable {
    func request<T: Decodable>(_ endpoint: APIEndpoint, as type: T.Type) async throws -> T
}

final class APIClient: APIClientProtocol, Sendable {
    private let session: URLSession
    private let apiKey: String
    private let decoder: JSONDecoder

    init(
        session: URLSession = .shared,
        apiKey: String = Config.apiKey,
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.session = session
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        self.decoder = decoder
    }

    func request<T: Decodable>(_ endpoint: APIEndpoint, as type: T.Type) async throws -> T {
        guard !apiKey.isEmpty else {
            throw APIError.missingAPIKey
        }

        let url = try endpoint.makeURL()
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            if error.code == .cancelled {
                throw CancellationError()
            }
            throw Self.mapURLError(error)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw APIError.network
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw Self.mapErrorResponse(data: data, statusCode: httpResponse.statusCode)
        }

        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw APIError.decoding
        }
    }

    private static func mapURLError(_ error: URLError) -> APIError {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
            return .offline
        case .timedOut:
            return .timedOut
        default:
            return .network
        }
    }

    private static func mapErrorResponse(data: Data, statusCode: Int) -> APIError {
        let response = try? JSONDecoder().decode(APIErrorResponse.self, from: data)
        let code = response?.code ?? ""
        let message = response?.message ?? ""

        if statusCode == 429 || code == "rateLimited" {
            return .rateLimited
        }

        switch code {
        case "apiKeyDisabled", "apiKeyExhausted", "apiKeyInvalid", "apiKeyMissing":
            return .invalidAPIKey(code: code, message: message)
        default:
            break
        }

        if !code.isEmpty {
            return .api(code: code, message: message)
        }

        return .http(statusCode: statusCode, message: message.isEmpty ? nil : message)
    }
}
