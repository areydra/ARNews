import UIKit

@MainActor
protocol CategoriesRouterProtocol: AnyObject {
    func showSources(for category: NewsCategory)
}

@MainActor
final class CategoriesRouter: CategoriesRouterProtocol {
    weak var viewController: UIViewController?

    static func createModule() -> UIViewController {
        let interactor = CategoriesInteractor()
        let router = CategoriesRouter()
        let presenter = CategoriesPresenter(interactor: interactor, router: router)
        let viewController = CategoriesViewController(presenter: presenter)

        presenter.view = viewController
        router.viewController = viewController

        return viewController
    }

    func showSources(for category: NewsCategory) {
        let sourcesViewController = SourcesRouter.createModule(category: category)
        viewController?.navigationController?.pushViewController(sourcesViewController, animated: true)
    }
}
