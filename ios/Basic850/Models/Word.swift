import Foundation

struct Word: Identifiable, Codable, Hashable {
    let id: Int
    let word: String
    let category: String
    let translation: String
    let ipa: String
    let exampleSentence: String
    let exampleTranslation: String
    let levelIndex: Int
}

struct LevelInfo: Identifiable, Hashable {
    let id: Int
    let title: String
    let subtitle: String

    static let all: [LevelInfo] = [
        LevelInfo(id: 1, title: "动作动词", subtitle: "come, get, give…"),
        LevelInfo(id: 2, title: "助词与方向", subtitle: "be, do, have…"),
        LevelInfo(id: 3, title: "方位介词", subtitle: "after, at, in…"),
        LevelInfo(id: 4, title: "连词与介词", subtitle: "on, to, and…"),
        LevelInfo(id: 5, title: "关联与疑问", subtitle: "if, how, why…"),
        LevelInfo(id: 6, title: "家庭与房屋", subtitle: "father, house…"),
        LevelInfo(id: 7, title: "人体感官", subtitle: "eye, hand, head…"),
        LevelInfo(id: 8, title: "美食与饮品", subtitle: "food, water…"),
        LevelInfo(id: 9, title: "常用状态", subtitle: "good, big, hot…"),
        LevelInfo(id: 10, title: "色彩与情绪", subtitle: "red, happy…"),
        LevelInfo(id: 11, title: "时空领域", subtitle: "time, day, world…"),
        LevelInfo(id: 12, title: "学校与工作", subtitle: "school, friend…"),
        LevelInfo(id: 13, title: "自然与天气", subtitle: "sun, rain, sea…"),
        LevelInfo(id: 14, title: "抽象特征", subtitle: "easy, true, quiet…"),
        LevelInfo(id: 15, title: "穿戴与物品", subtitle: "coat, bag, table…")
    ]
}

enum WordCategory: String, CaseIterable, Identifiable {
    case all = "全部"
    case operations = "Operations"
    case generalNouns = "General Nouns"
    case picturableNouns = "Picturable Nouns"
    case adjectives = "Adjectives"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "全部"
        case .operations: return "功能词"
        case .generalNouns: return "一般名词"
        case .picturableNouns: return "具象名词"
        case .adjectives: return "形容词"
        }
    }
}
