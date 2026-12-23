import Foundation

@MainActor
protocol ArticlesInteractorProtocol {
    func fetchArticles(
        sourceId: String,
        query: String?,
        page: Int,
        pageSize: Int
    ) async throws -> ArticlesResponse
}

@MainActor
final class ArticlesInteractor: ArticlesInteractorProtocol {
    private let apiClient: APIClientProtocol

    init(apiClient: APIClientProtocol = APIClient()) {
        self.apiClient = apiClient
    }

    func fetchArticles(
        sourceId: String,
        query: String?,
        page: Int,
        pageSize: Int
    ) async throws -> ArticlesResponse {
        let response = try await apiClient.request(
            .articles(
                sourceId: sourceId,
                query: query,
                page: page,
                pageSize: pageSize
            ),
            as: ArticlesResponse.self
        )
        let cleanedArticles = response.articles.filter { article in
            article.title != "[Removed]"
                && !article.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return ArticlesResponse(
            status: response.status,
            totalResults: response.totalResults,
            articles: cleanedArticles
        )
    }
}
