import Foundation

@MainActor
protocol ArticleDetailPresenterProtocol: AnyObject {
    var displayURLString: String { get }
    func viewDidLoad()
    func webViewDidCommitNavigation()
    func webViewDidFinishLoading()
    func webViewDidFailLoading(message: String)
    func retry()
    func didTapBack()
    func didTapShare()
}

@MainActor
final class ArticleDetailPresenter: ArticleDetailPresenterProtocol {
    enum ViewState: Equatable {
        case loading
        case loaded
        case error(String)
    }

    weak var view: ArticleDetailViewProtocol?
    private let interactor: ArticleDetailInteractorProtocol
    private let router: ArticleDetailRouterProtocol

    private(set) var state: ViewState = .loading

    var displayURLString: String {
        let url = interactor.item.url
        guard var host = url.host else {
            return url.absoluteString
        }

        if host.hasPrefix("www.") {
            host.removeFirst(4)
        }

        let path = url.path == "/" ? "" : url.path
        return host + path
    }

    init(
        interactor: ArticleDetailInteractorProtocol,
        router: ArticleDetailRouterProtocol
    ) {
        self.interactor = interactor
        self.router = router
    }

    func viewDidLoad() {
        loadArticle()
    }

    func retry() {
        loadArticle()
    }

    func webViewDidCommitNavigation() {
        markContentLoaded()
    }

    func webViewDidFinishLoading() {
        markContentLoaded()
    }

    func webViewDidFailLoading(message: String) {
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let errorMessage = trimmedMessage.isEmpty
            ? "Unable to load this article."
            : trimmedMessage
        state = .error(errorMessage)
        view?.render(state: .error(errorMessage))
    }

    func didTapBack() {
        router.pop()
    }

    func didTapShare() {
        view?.presentShare(url: interactor.item.url)
    }

    private func loadArticle() {
        state = .loading
        view?.render(state: .loading)
        view?.load(request: interactor.makeRequest())
    }

    private func markContentLoaded() {
        guard state == .loading else {
            return
        }
        state = .loaded
        view?.render(state: .loaded)
    }
}
