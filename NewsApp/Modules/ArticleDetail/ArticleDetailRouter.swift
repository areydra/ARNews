import UIKit

@MainActor
protocol ArticleDetailRouterProtocol: AnyObject {
    func pop()
}

@MainActor
final class ArticleDetailRouter: ArticleDetailRouterProtocol {
    weak var viewController: UIViewController?

    static func createModule(item: ArticleDetailItem) -> UIViewController {
        let interactor = ArticleDetailInteractor(item: item)
        let router = ArticleDetailRouter()
        let presenter = ArticleDetailPresenter(
            interactor: interactor,
            router: router
        )
        let viewController = ArticleDetailViewController(presenter: presenter)

        presenter.view = viewController
        router.viewController = viewController

        return viewController
    }

    func pop() {
        viewController?.navigationController?.popViewController(animated: true)
    }
}
