import Foundation

@MainActor
protocol ArticlesPresenterProtocol: AnyObject {
    var categoryTitle: String { get }
    var sourceTitle: String { get }
    var articles: [Article] { get }
    func viewDidLoad()
    func searchQuerySubmitted(_ query: String)
    func refresh()
    func loadNextPage()
    func didSelectArticle(at index: Int)
    func retry()
}

@MainActor
final class ArticlesPresenter: ArticlesPresenterProtocol {
    enum ViewState: Equatable {
        case loading
        case loaded
        case empty
        case error(String)
    }

    private static let pageSize = 20

    weak var view: ArticlesViewProtocol?
    private let category: NewsCategory
    private let source: NewsSource
    private let interactor: ArticlesInteractorProtocol
    private let router: ArticlesRouterProtocol

    private var currentQuery: String?
    private var currentPage = 1
    private var totalResults = 0
    private var requestID = 0
    private var loadTask: Task<Void, Never>?
    private var paginationTask: Task<Void, Never>?
    private var isLoadingFirstPage = false

    private(set) var articles: [Article] = []
    private(set) var hasMore = false
    private(set) var isLoadingMore = false
    private(set) var state: ViewState = .loading

    var categoryTitle: String {
        category.title
    }

    var sourceTitle: String {
        source.name
    }

    init(
        category: NewsCategory,
        source: NewsSource,
        interactor: ArticlesInteractorProtocol,
        router: ArticlesRouterProtocol
    ) {
        self.category = category
        self.source = source
        self.interactor = interactor
        self.router = router
    }

    func viewDidLoad() {
        loadFirstPage(showLoading: true, query: currentQuery)
    }

    func retry() {
        loadFirstPage(showLoading: true, query: currentQuery)
    }

    func searchQuerySubmitted(_ query: String) {
        let normalizedQuery = Self.normalizedQuery(query)
        guard normalizedQuery != currentQuery else {
            return
        }

        currentQuery = normalizedQuery
        loadFirstPage(showLoading: true, query: normalizedQuery)
    }

    func refresh() {
        loadFirstPage(showLoading: false, query: currentQuery)
    }

    func loadNextPage() {
        guard state == .loaded,
              hasMore,
              !isLoadingMore,
              !isLoadingFirstPage else {
            return
        }

        isLoadingMore = true
        view?.setLoadingMore(true)
        let nextPage = currentPage + 1
        let currentRequestID = requestID
        let query = currentQuery

        paginationTask?.cancel()
        paginationTask = Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            do {
                let response = try await self.interactor.fetchArticles(
                    sourceId: self.source.id,
                    query: query,
                    page: nextPage,
                    pageSize: Self.pageSize
                )
                guard !Task.isCancelled, self.requestID == currentRequestID else {
                    return
                }

                let existingURLs = Set(self.articles.map(\.url))
                let newArticles = Self.uniqueArticles(
                    response.articles,
                    excluding: existingURLs
                )
                self.articles.append(contentsOf: newArticles)
                self.currentPage = nextPage
                self.totalResults = response.totalResults
                self.hasMore = self.articles.count < self.totalResults
                    && !response.articles.isEmpty
                self.isLoadingMore = false
                self.paginationTask = nil
                self.view?.setLoadingMore(false)
                self.state = self.articles.isEmpty ? .empty : .loaded
                self.view?.render(state: self.state)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, self.requestID == currentRequestID else {
                    return
                }

                self.isLoadingMore = false
                self.paginationTask = nil
                self.handleError(error)
            }
        }
    }

    func didSelectArticle(at index: Int) {
        guard articles.indices.contains(index) else {
            return
        }
        router.showArticleDetail(for: articles[index])
    }

    private func loadFirstPage(showLoading: Bool, query: String?) {
        loadTask?.cancel()
        paginationTask?.cancel()
        paginationTask = nil
        isLoadingMore = false
        view?.setLoadingMore(false)

        requestID += 1
        let currentRequestID = requestID
        currentPage = 1
        isLoadingFirstPage = true

        if showLoading {
            state = .loading
            view?.render(state: .loading)
        }

        loadTask = Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            do {
                let response = try await self.interactor.fetchArticles(
                    sourceId: self.source.id,
                    query: query,
                    page: 1,
                    pageSize: Self.pageSize
                )
                guard !Task.isCancelled, self.requestID == currentRequestID else {
                    return
                }

                self.applyFirstPage(response)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, self.requestID == currentRequestID else {
                    return
                }

                self.handleError(error)
            }
        }
    }

    private func applyFirstPage(_ response: ArticlesResponse) {
        articles = Self.uniqueArticles(response.articles, excluding: [])
        totalResults = response.totalResults
        currentPage = 1
        hasMore = articles.count < totalResults && !response.articles.isEmpty
        isLoadingFirstPage = false
        isLoadingMore = false
        state = articles.isEmpty ? .empty : .loaded
        view?.render(state: state)
    }

    private func handleError(_ error: Error) {
        isLoadingFirstPage = false
        isLoadingMore = false
        view?.setLoadingMore(false)
        let message = error.localizedDescription
        state = .error(message)
        view?.render(state: .error(message))
    }

    private static func uniqueArticles(
        _ incoming: [Article],
        excluding existingURLs: Set<String>
    ) -> [Article] {
        var seenURLs = existingURLs
        var uniqueArticles: [Article] = []

        for article in incoming {
            guard !seenURLs.contains(article.url) else {
                continue
            }
            seenURLs.insert(article.url)
            uniqueArticles.append(article)
        }

        return uniqueArticles
    }

    private static func normalizedQuery(_ query: String) -> String? {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedQuery.isEmpty ? nil : trimmedQuery
    }
}
