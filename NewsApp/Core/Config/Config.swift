import Foundation

enum Config {
    private static let placeholderAPIKey = "REPLACE_WITH_YOUR_NEWSAPI_KEY"

    static let apiKey: String = {
        let rawValue = Bundle.main.object(forInfoDictionaryKey: "APIKey") as? String ?? ""
        let value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !value.isEmpty,
              value != "$(API_KEY)",
              value != placeholderAPIKey else {
            return ""
        }

        return value
    }()
}
