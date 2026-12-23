import Foundation

extension Date {
    static func fromISO8601(_ rawValue: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: rawValue) {
            return date
        }

        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: rawValue)
    }

    var formattedArticleDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "d MMM, yyyy"
        return formatter.string(from: self)
    }
}

extension String {
    var formattedArticleDate: String? {
        Date.fromISO8601(self)?.formattedArticleDate
    }
}
