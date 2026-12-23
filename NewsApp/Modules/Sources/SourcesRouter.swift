import UIKit

@MainActor
protocol SourcesRouterProtocol: AnyObject {
    func showArticles(for source: NewsSource)
}

@MainActor
final class SourcesRouter: SourcesRouterProtocol {
    weak var viewController: UIViewController?
    private let category: NewsCategory

    init(category: NewsCategory) {
        self.category = category
    }

    static func createModule(category: NewsCategory) -> UIViewController {
        let interactor = SourcesInteractor()
        let router = SourcesRouter(category: category)
        let presenter = SourcesPresenter(
            category: category,
            interactor: interactor,
            router: router
        )
        let viewController = SourcesViewController(presenter: presenter)

        presenter.view = viewController
        router.viewController = viewController

        return viewController
    }

    func showArticles(for source: NewsSource) {
        let articlesViewController = ArticlesRouter.createModule(
            category: category,
            source: source
        )
        viewController?.navigationController?.pushViewController(
            articlesViewController,
            animated: true
        )
    }
}
