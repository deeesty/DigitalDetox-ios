import SwiftUI
import Charts

struct AnalyticsView: View {
    @ObservedObject var screenTimeManager: ScreenTimeManager
    
    var pieChartData: [AppUsageData] {
        screenTimeManager.appUsageMinutes.map { key, value in
            AppUsageData(
                appName: key,
                minutes: value,
                icon: screenTimeManager.getAppIcon(for: key),
                category: screenTimeManager.getAppCategory(for: key),
                isBlocked: screenTimeManager.isAppBlocked(key),
                blockedInModes: screenTimeManager.getBlockedModes(for: key)
            )
        }.sorted { $0.minutes > $1.minutes }
    }
    
    var weekChartData: [WeekDayData] {
        let days = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
        
        let calendar = Calendar.current
        let iosWeekday = calendar.component(.weekday, from: Date())
        let todayIndex = (iosWeekday + 5) % 7
        
        return zip(days.indices, screenTimeManager.weeklyUsage).map { index, minutes in
            WeekDayData(
                day: days[index],
                minutes: minutes,
                isToday: (index == todayIndex)
            )
        }
    }
    
    var totalMinutesToday: Int {
        pieChartData.reduce(0) { $0 + $1.minutes }
    }
    
    var dailyTip: String {
        guard !pieChartData.isEmpty, totalMinutesToday > 0 else {
            return "Запустите симулятор, чтобы увидеть статистику и получить персональные советы! 🚀"
        }
        var categoryMinutes: [String: Int] = [:]
        for item in pieChartData {
            categoryMinutes[item.category, default: 0] += item.minutes
        }
        
        let sortedCategories = categoryMinutes.sorted { $0.value > $1.value }
        
        guard let topCategory = sortedCategories.first else {
            return "Продолжайте в том же духе! Вы хорошо контролируете экранное время. 🌟"
        }
        
        let isTie = sortedCategories.count > 1 && sortedCategories[0].value == sortedCategories[1].value
        
        if isTie {
            return "У вас сбалансированное использование разных типов приложений. Отличный контроль! ⚖️"
        }
        
        switch topCategory.key {
        case "Соцсети":
            return "Общение — это хорошо, но бесконечная лента крадет время. Попробуйте установить дневной лимит на соцсети. 📱"
            
        case "Мессенджеры":
            return "Постоянные уведомления сильно отвлекают. Попробуйте проверять чаты по расписанию, а не каждые 5 минут. 💬"
            
        case "Браузеры":
            return "Бесконечный серфинг в интернете снижает продуктивность. Закройте лишние вкладки и вернитесь к важным делам. 🌐"
            
        case "Развлечения":
            return "Отдых важен, но не позволяйте играм и видео заменять реальную жизнь. Самое время сделать цифровой детокс! 🎮"
            
        case "Продуктивность":
            return "Отличная работа! Вы эффективно используете телефон для важных задач. Так держать! 💼"
            
        case "Системные":
            return "Системные приложения занимают необычно много времени. Проверьте настройки и ограничьте фоновые процессы. ⚙️"
            
        default:
            return "Продолжайте в том же духе! Вы хорошо контролируете свое экранное время. 🌟"
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(alignment: .leading) {
                        Text("Распределение времени сегодня")
                            .font(.headline)
                        Text("Всего: \(totalMinutesToday) мин")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        if pieChartData.isEmpty {
                            EmptyStateView()
                        } else {
                            Chart(pieChartData) { item in
                                SectorMark(
                                    angle: .value("Минуты", item.minutes),
                                    innerRadius: .ratio(0.5),
                                    angularInset: 1.5
                                )
                                .foregroundStyle(by: .value("Приложение", item.appName))
                                .annotation(position: .overlay) {
                                    Image(systemName: item.icon.isEmpty ? "app.fill" : item.icon)
                                        .font(.caption2)
                                        .foregroundColor(.white)
                                        .shadow(radius: 1)
                                }
                            }
                            .frame(height: 250)
                            .chartLegend(position: .bottom)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(radius: 2)

                    if !pieChartData.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Детализация")
                                .font(.headline)
                            
                            ForEach(pieChartData) { item in
                                HStack {
                                    Image(systemName: item.icon.isEmpty ? "app.fill" : item.icon)
                                        .foregroundColor(item.isBlocked ? .red : .blue)
                                        .frame(width: 30)
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.appName).font(.body)
                                        Text(item.category).font(.caption).foregroundColor(.secondary)
                                        
                                        if !item.blockedInModes.isEmpty {
                                            Text("🚫 В режимах: \(item.blockedInModes.map { $0.displayName }.joined(separator: ", "))")
                                                .font(.caption2)
                                                .foregroundColor(.red)
                                        }
                                    }
                                    
                                    Spacer()
                                    
                                    Text("\(item.minutes) мин")
                                        .font(.headline)
                                        .foregroundColor(item.isBlocked ? .red : .green)
                                }
                                .padding(.vertical, 5)
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(12)
                        .shadow(radius: 2)
                    }

                    VStack(alignment: .leading) {
                        Text("Активность за неделю")
                            .font(.headline)
                        
                        if weekChartData.allSatisfy({ $0.minutes == 0 }) {
                            Text("Нет данных за эту неделю")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 20)
                        } else {
                            Chart(weekChartData) { item in
                                BarMark(
                                    x: .value("День", item.day),
                                    y: .value("Минуты", item.minutes)
                                )
                                .foregroundStyle(item.isToday ? Color.blue : Color.gray.opacity(0.5))
                                .cornerRadius(4)
                            }
                            .frame(height: 200)
                            .chartYAxis {
                                AxisMarks(position: .leading)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(radius: 2)

                    HStack(alignment: .top, spacing: 15) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundColor(.yellow)
                            .font(.title2)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Совет дня")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text(dailyTip)
                                .font(.body)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.yellow.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    Button("Сбросить все данные") {
                        screenTimeManager.resetData()
                    }
                    .foregroundColor(.red)
                    .padding(.top)
                }
                .padding(.top)
            }
            .navigationTitle("Аналитика")
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.pie.fill")
                .font(.system(size: 40))
                .foregroundColor(.gray)
            Text("Нет данных")
                .foregroundColor(.secondary)
            Text("Запустите таймер в симуляторе.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

struct AppUsageData: Identifiable {
    let id = UUID()
    let appName: String
    let minutes: Int
    let icon: String
    let category: String
    let isBlocked: Bool
    let blockedInModes: [DetoxMode]
    
    init(appName: String, minutes: Int, icon: String, category: String, isBlocked: Bool = false, blockedInModes: [DetoxMode] = []) {
        self.appName = appName
        self.minutes = minutes
        self.icon = icon
        self.category = category
        self.isBlocked = isBlocked
        self.blockedInModes = blockedInModes
    }
}
