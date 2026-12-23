import Foundation

enum APIEndpoint {
    case sources(category: String)
    case articles(sourceId: String, query: String?, page: Int, pageSize: Int)

    private static let baseURLString = "https://newsapi.org"

    func makeURL() throws -> URL {
        guard var components = URLComponents(string: Self.baseURLString) else {
            throw APIError.invalidURL
        }

        components.path = path
        components.queryItems = queryItems.isEmpty ? nil : queryItems

        guard let url = components.url else {
            throw APIError.invalidURL
        }

        return url
    }

    private var path: String {
        switch self {
        case .sources:
            return "/v2/top-headlines/sources"
        case .articles:
            return "/v2/everything"
        }
    }

    private var queryItems: [URLQueryItem] {
        switch self {
        case .sources(let category):
            return [
                URLQueryItem(name: "category", value: category)
            ]
        case .articles(let sourceId, let query, let page, let pageSize):
            var items = [
                URLQueryItem(name: "sources", value: sourceId)
            ]

            if let query {
                let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmedQuery.isEmpty {
                    items.append(URLQueryItem(name: "q", value: trimmedQuery))
                }
            }

            items.append(URLQueryItem(name: "page", value: String(page)))
            items.append(URLQueryItem(name: "pageSize", value: String(pageSize)))
            return items
        }
    }
}
