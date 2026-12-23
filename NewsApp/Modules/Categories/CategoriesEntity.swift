import Foundation

enum NewsCategory: String, CaseIterable {
    case business, entertainment, general, health, science, sports, technology

    var title: String {
        rawValue.capitalized
    }

    var iconName: String {
        switch self {
        case .business:
            return "briefcase.fill"
        case .entertainment:
            return "film.fill"
        case .general:
            return "newspaper.fill"
        case .health:
            return "heart.fill"
        case .science:
            return "flask.fill"
        case .sports:
            return "sportscourt.fill"
        case .technology:
            return "cpu.fill"
        }
    }
}
