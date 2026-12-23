import Foundation

@MainActor
protocol ArticleDetailInteractorProtocol {
    var item: ArticleDetailItem { get }
    func makeRequest() -> URLRequest
}

@MainActor
final class ArticleDetailInteractor: ArticleDetailInteractorProtocol {
    let item: ArticleDetailItem

    init(item: ArticleDetailItem) {
        self.item = item
    }

    func makeRequest() -> URLRequest {
        URLRequest(url: item.url)
    }
}
