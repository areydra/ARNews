import Foundation

enum APIError: Error, Equatable {
    case missingAPIKey
    case invalidURL
    case offline
    case timedOut
    case network
    case invalidResponse
    case decoding
    case invalidAPIKey(code: String, message: String)
    case rateLimited
    case api(code: String, message: String)
    case http(statusCode: Int, message: String?)
}

extension APIError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "NewsAPI key is missing. Add API_KEY to Config.xcconfig and rebuild."
        case .invalidURL:
            return "The request URL is invalid."
        case .offline:
            return "No internet connection. Check your connection and try again."
        case .timedOut:
            return "The request timed out. Please try again."
        case .network:
            return "Unable to reach NewsAPI. Please try again."
        case .invalidResponse:
            return "The server returned an unexpected response."
        case .decoding:
            return "The response from NewsAPI could not be read."
        case .invalidAPIKey(_, let message):
            return message.isEmpty
                ? "NewsAPI rejected the API key. Check Config.xcconfig and try again."
                : message
        case .rateLimited:
            return "Too many requests. Please wait a moment and try again."
        case .api(_, let message):
            return message.isEmpty
                ? "The request could not be completed."
                : message
        case .http(let statusCode, let message):
            if let message, !message.isEmpty {
                return message
            }
            return "Request failed (HTTP \(statusCode))."
        }
    }
}

struct APIErrorResponse: Decodable {
    let status: String
    let code: String
    let message: String
}
