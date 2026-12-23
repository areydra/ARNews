import Foundation

struct SourcesResponse: Decodable {
    let status: String
    let sources: [NewsSource]
}

struct NewsSource: Decodable, Hashable {
    let id: String
    let name: String
    let description: String
    let url: String
    let category: String
    let language: String
    let country: String

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: NewsSource, rhs: NewsSource) -> Bool {
        lhs.id == rhs.id
    }

    var initial: String {
        String(name.prefix(1)).uppercased()
    }
}
