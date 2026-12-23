import Foundation

protocol CategoriesInteractorProtocol {
    func fetchCategories() -> [NewsCategory]
}

final class CategoriesInteractor: CategoriesInteractorProtocol {
    func fetchCategories() -> [NewsCategory] {
        NewsCategory.allCases
    }
}
