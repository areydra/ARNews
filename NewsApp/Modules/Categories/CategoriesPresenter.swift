import Foundation

@MainActor
protocol CategoriesPresenterProtocol: AnyObject {
    var categories: [NewsCategory] { get }
    func viewDidLoad()
    func didSelectCategory(at index: Int)
    func retry()
}

@MainActor
final class CategoriesPresenter: CategoriesPresenterProtocol {
    enum ViewState: Equatable {
        case loading
        case loaded
        case empty
        case error(String)
    }

    weak var view: CategoriesViewProtocol?
    private let interactor: CategoriesInteractorProtocol
    private let router: CategoriesRouterProtocol
    private(set) var categories: [NewsCategory] = []
    private(set) var state: ViewState = .loading

    init(interactor: CategoriesInteractorProtocol, router: CategoriesRouterProtocol) {
        self.interactor = interactor
        self.router = router
    }

    func viewDidLoad() {
        loadCategories()
    }

    func didSelectCategory(at index: Int) {
        guard categories.indices.contains(index) else {
            return
        }
        router.showSources(for: categories[index])
    }

    func retry() {
        loadCategories()
    }

    private func loadCategories() {
        state = .loading
        view?.render(state: state)

        categories = interactor.fetchCategories()

        let nextState: ViewState = categories.isEmpty ? .empty : .loaded
        state = nextState
        view?.render(state: nextState)
    }
}
