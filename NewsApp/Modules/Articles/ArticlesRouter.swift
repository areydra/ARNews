import UIKit

@MainActor
protocol ArticlesRouterProtocol: AnyObject {
    func showArticleDetail(for article: Article)
}

@MainActor
final class ArticlesRouter: ArticlesRouterProtocol {
    weak var viewController: UIViewController?

    static func createModule(category: NewsCategory, source: NewsSource) -> UIViewController {
        let interactor = ArticlesInteractor()
        let router = ArticlesRouter()
        let presenter = ArticlesPresenter(
            category: category,
            source: source,
            interactor: interactor,
            router: router
        )
        let viewController = ArticlesViewController(presenter: presenter)

        presenter.view = viewController
        router.viewController = viewController

        return viewController
    }

    func showArticleDetail(for article: Article) {
        let rawURL = article.url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: rawURL) else {
            return
        }
        let item = ArticleDetailItem(title: article.title, url: url)
        let articleDetailViewController = ArticleDetailRouter.createModule(item: item)

        viewController?.navigationController?.pushViewController(
            articleDetailViewController,
            animated: true
        )
    }
}
