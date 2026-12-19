import Foundation

enum WordCatalog {
    static let words: [Word] = load()

    static func words(forLevel level: Int) -> [Word] {
        words.filter { $0.levelIndex == level }
    }

    static func word(id: Int) -> Word? {
        words.first { $0.id == id }
    }

    private static func load() -> [Word] {
        guard let url = Bundle.main.url(forResource: "words", withExtension: "json") else {
            assertionFailure("Missing bundled words.json")
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([Word].self, from: data)
        } catch {
            assertionFailure("Failed to decode words.json: \(error)")
            return []
        }
    }
}
