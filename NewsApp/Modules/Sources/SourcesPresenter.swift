import Foundation

@MainActor
protocol SourcesPresenterProtocol: AnyObject {
    var categoryTitle: String { get }
    var sources: [NewsSource] { get }
    func viewDidLoad()
    func searchQueryChanged(_ query: String)
    func loadNextPage()
    func didSelectSource(at index: Int)
    func retry()
}

@MainActor
final class SourcesPresenter: SourcesPresenterProtocol {
    enum ViewState: Equatable {
        case loading
        case loaded
        case empty
        case error(String)
    }

    private static let pageSize = 20

    weak var view: SourcesViewProtocol?
    private let category: NewsCategory
    private let interactor: SourcesInteractorProtocol
    private let router: SourcesRouterProtocol

    private var allSources: [NewsSource] = []
    private var filteredSources: [NewsSource] = []
    private var searchQuery = ""
    private var currentPage = 1
    private var hasLoadedSources = false
    private var loadTask: Task<Void, Never>?
    private var paginationTask: Task<Void, Never>?

    private(set) var sources: [NewsSource] = []
    private(set) var hasMore = false
    private(set) var isLoadingMore = false
    private(set) var state: ViewState = .loading

    var categoryTitle: String {
        category.title
    }

    init(
        category: NewsCategory,
        interactor: SourcesInteractorProtocol,
        router: SourcesRouterProtocol
    ) {
        self.category = category
        self.interactor = interactor
        self.router = router
    }

    func viewDidLoad() {
        loadSources()
    }

    func retry() {
        loadSources()
    }

    func searchQueryChanged(_ query: String) {
        searchQuery = query
        guard hasLoadedSources else {
            return
        }
        applyFilterAndResetPagination()
    }

    func loadNextPage() {
        guard state == .loaded, hasMore, !isLoadingMore else {
            return
        }

        isLoadingMore = true
        view?.setLoadingMore(true)
        paginationTask?.cancel()
        paginationTask = Task { @MainActor [weak self] in
            await Task.yield()
            guard let self, !Task.isCancelled, self.isLoadingMore else {
                return
            }

            self.currentPage += 1
            self.updateVisibleSources()
            self.isLoadingMore = false
            self.paginationTask = nil
            self.view?.setLoadingMore(false)
            self.state = .loaded
            self.view?.render(state: .loaded)
        }
    }

    func didSelectSource(at index: Int) {
        guard sources.indices.contains(index) else {
            return
        }
        router.showArticles(for: sources[index])
    }

    private func loadSources() {
        loadTask?.cancel()
        paginationTask?.cancel()
        paginationTask = nil
        isLoadingMore = false
        hasLoadedSources = false
        view?.setLoadingMore(false)

        state = .loading
        view?.render(state: .loading)

        loadTask = Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            do {
                let fetchedSources = try await self.interactor.fetchSources(category: self.category)
                guard !Task.isCancelled else {
                    return
                }

                self.allSources = fetchedSources
                self.hasLoadedSources = true
                self.applyFilterAndResetPagination()
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else {
                    return
                }

                self.state = .error(error.localizedDescription)
                self.view?.render(state: .error(error.localizedDescription))
            }
        }
    }

    private func applyFilterAndResetPagination() {
        paginationTask?.cancel()
        paginationTask = nil
        isLoadingMore = false
        currentPage = 1
        view?.setLoadingMore(false)

        filteredSources = interactor.filterSources(allSources, query: searchQuery)
        updateVisibleSources()

        state = sources.isEmpty ? .empty : .loaded
        view?.render(state: state)
    }

    private func updateVisibleSources() {
        let visibleCount = min(filteredSources.count, currentPage * Self.pageSize)
        sources = Array(filteredSources.prefix(visibleCount))
        hasMore = visibleCount < filteredSources.count
    }
}
