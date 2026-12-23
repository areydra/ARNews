import Foundation

@MainActor
protocol SourcesInteractorProtocol {
    func fetchSources(category: NewsCategory) async throws -> [NewsSource]
    func filterSources(_ sources: [NewsSource], query: String) -> [NewsSource]
}

@MainActor
final class SourcesInteractor: SourcesInteractorProtocol {
    private let apiClient: APIClientProtocol

    init(apiClient: APIClientProtocol = APIClient()) {
        self.apiClient = apiClient
    }

    func fetchSources(category: NewsCategory) async throws -> [NewsSource] {
        let response = try await apiClient.request(
            .sources(category: category.rawValue),
            as: SourcesResponse.self
        )
        return response.sources
    }

    func filterSources(_ sources: [NewsSource], query: String) -> [NewsSource] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            return sources
        }

        return sources.filter { source in
            source.name.localizedCaseInsensitiveContains(trimmedQuery)
                || source.description.localizedCaseInsensitiveContains(trimmedQuery)
        }
    }
}
