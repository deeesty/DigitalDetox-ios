import Foundation

struct DayData: Identifiable {
    let id = UUID()
    let day: String
    let minutes: Int
    let isHighlighted: Bool
}

struct CategoryData: Identifiable {
    let id = UUID()
    let category: String
    let minutes: Int
    let color: String
}
