import UIKit

@MainActor
protocol SourcesRouterProtocol: AnyObject {
    func showArticles(for source: NewsSource)
}

@MainActor
final class SourcesRouter: SourcesRouterProtocol {
    weak var viewController: UIViewController?

    static func createModule(category: NewsCategory) -> UIViewController {
        let interactor = SourcesInteractor()
        let router = SourcesRouter()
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
        let placeholderViewController = UIViewController()
        placeholderViewController.title = source.name
        placeholderViewController.view.backgroundColor = .systemBackground
        placeholderViewController.navigationItem.largeTitleDisplayMode = .never

        viewController?.navigationController?.pushViewController(placeholderViewController, animated: true)
    }
}
