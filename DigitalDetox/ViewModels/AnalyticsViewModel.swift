import Foundation
import Combine

class AnalyticsViewModel: ObservableObject {
    @Published var weeklyData: [DayData] = []
    @Published var categoryData: [CategoryData] = []
    @Published var tip: String = ""
    
    init() {
        loadMockData()
    }
    
    private func loadMockData() {
        weeklyData = [
            DayData(day: "Пн", minutes: 120, isHighlighted: false),
            DayData(day: "Вт", minutes: 150, isHighlighted: true),
            DayData(day: "Ср", minutes: 90, isHighlighted: false),
            DayData(day: "Чт", minutes: 110, isHighlighted: false),
            DayData(day: "Пт", minutes: 180, isHighlighted: false),
            DayData(day: "Сб", minutes: 240, isHighlighted: false),
            DayData(day: "Вс", minutes: 200, isHighlighted: false)
        ]
        
        categoryData = [
            CategoryData(category: "Соцсети", minutes: 180, color: "red"),
            CategoryData(category: "Работа", minutes: 240, color: "blue"),
            CategoryData(category: "Развлечения", minutes: 90, color: "purple"),
            CategoryData(category: "Другое", minutes: 60, color: "gray")
        ]
        
        tip = ""
    }
    
    var totalMinutes: Int {
        weeklyData.reduce(0) { $0 + $1.minutes }
    }
}
