import Combine
import Foundation
import SwiftUI

#if canImport(FamilyControls)
    import FamilyControls
    import ManagedSettings
#endif

class ScreenTimeManager: ObservableObject {
    private let appsProvider = SystemAppsProvider.shared

    @Published var allowedAppsByMode: [DetoxMode: [String]] = [:]
    @Published var blockedAppsByMode: [DetoxMode: [String]] = [:]

    @Published var appUsageMinutes: [String: Int] = [:]
    @Published var weeklyUsage: [Int] = [0, 0, 0, 0, 0, 0, 0]

    init() {
        allowedAppsByMode[.work] = ["Почта", "Карты", "Телефон", "Заметки"]
        blockedAppsByMode[.work] = ["VK", "Instagram", "TikTok", "YouTube"]

        allowedAppsByMode[.rest] = ["Сообщения", "Телефон", "YouTube"]
        blockedAppsByMode[.rest] = ["Почта", "Заметки", "Файлы"]

        allowedAppsByMode[.sleep] = ["Телефон", "Часы", "Здоровье"]
        blockedAppsByMode[.sleep] = [
            "VK", "Instagram", "TikTok", "YouTube", "Telegram", "Почта",
        ]

        allowedAppsByMode[.transport] = [
            "Карты", "Телефон", "Музыка", "Подкасты",
        ]
        blockedAppsByMode[.transport] = ["Почта", "Заметки", "Файлы"]

        #if targetEnvironment(simulator)
            print("Симулятор: Загружены режимные правила Screen Time")
            for mode in DetoxMode.allCases {
                let allowed = getAllowedApps(for: mode)
                let blocked = getBlockedApps(for: mode)
                print(
                    "  \(mode.displayName): \(allowed.count) разрешено, \(blocked.count) заблокировано"
                )
                print("    \(allowed.joined(separator: ", "))")
                print("    \(blocked.joined(separator: ", "))")
            }
        #endif
    }

    func getAllowedApps(for mode: DetoxMode) -> [String] {
        return allowedAppsByMode[mode] ?? []
    }

    func getBlockedApps(for mode: DetoxMode) -> [String] {
        return blockedAppsByMode[mode] ?? []
    }

    func addApp(toList listType: ListType, mode: DetoxMode, appName: String) {
        let name = appName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }

        if listType == .allowed {
            var list = getAllowedApps(for: mode)
            if !list.contains(name) { list.append(name) }
            allowedAppsByMode[mode] = list

            var blockedList = getBlockedApps(for: mode)
            blockedList.removeAll { $0 == name }
            blockedAppsByMode[mode] = blockedList
        } else {
            var list = getBlockedApps(for: mode)
            if !list.contains(name) { list.append(name) }
            blockedAppsByMode[mode] = list

            var allowedList = getAllowedApps(for: mode)
            allowedList.removeAll { $0 == name }
            allowedAppsByMode[mode] = allowedList
        }
    }

    func removeApp(
        fromList listType: ListType,
        mode: DetoxMode,
        appName: String
    ) {
        if listType == .allowed {
            var list = getAllowedApps(for: mode)
            list.removeAll { $0 == appName }
            allowedAppsByMode[mode] = list
        } else {
            var list = getBlockedApps(for: mode)
            list.removeAll { $0 == appName }
            blockedAppsByMode[mode] = list
        }
        appUsageMinutes[appName] = nil
    }

    func simulateAppUsage(appName: String, minutes: Int) {
        appUsageMinutes[appName, default: 0] += minutes
        
        let calendar = Calendar.current
        let today = Date()
        let iosWeekday = calendar.component(.weekday, from: today)
        let todayIndex = (iosWeekday + 5) % 7

        if weeklyUsage.count < 7 {
            weeklyUsage = [0, 0, 0, 0, 0, 0, 0]
        }
        
        weeklyUsage[todayIndex] += minutes
        
        #if DEBUG
        let days = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
        print("Статистика: +\(minutes) мин в \(days[todayIndex]) (индекс \(todayIndex))")
        #endif
        
        saveCheatProofData()
    }
    
    func resetData() {
        appUsageMinutes.removeAll()
        weeklyUsage = [0, 0, 0, 0, 0, 0, 0]
        
        KeychainManager.delete(key: "anti_cheat_total_minutes")
        KeychainManager.delete(key: "anti_cheat_weekly_usage")
        KeychainManager.delete(key: "anti_cheat_app_usage")
        KeychainManager.delete(key: "anti_cheat_is_returning_user")
        
        #if DEBUG
        print("Данные пользователя и метки Anti-Cheat успешно и полностью сброшены.")
        #endif
    }

    func getWeeklyChartData() -> [WeekDayData] {
        let calendar = Calendar.current
        let today = Date()
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: today)
        
        guard let startOfWeek = calendar.date(from: components) else { return [] }
        
        var result: [WeekDayData] = []
        let daysOfWeek = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
        
        for i in 0..<7 {
            if let dayDate = calendar.date(byAdding: .day, value: i, to: startOfWeek) {
                let isToday = calendar.isDate(dayDate, inSameDayAs: today)
                let minutes = weeklyUsage[i]
                
                result.append(WeekDayData(
                    day: daysOfWeek[i],
                    minutes: minutes,
                    isToday: isToday
                ))
            }
        }
        return result
    }

    func getAppCategory(for appName: String) -> String {
        return appsProvider.getApp(byName: appName)?.category.rawValue
            ?? "Другое"
    }

    func getAllAvailableApps() -> [SystemApp] {
        return appsProvider.availableApps
    }

    func isAppBlocked(_ appName: String) -> Bool {
        for mode in DetoxMode.allCases {
            if let blocked = blockedAppsByMode[mode], blocked.contains(appName)
            {
                return true
            }
        }
        return false
    }

    func getBlockedModes(for appName: String) -> [DetoxMode] {
        return DetoxMode.allCases.filter { mode in
            blockedAppsByMode[mode]?.contains(appName) ?? false
        }
    }

    func getAppIcon(for appName: String) -> String {
        if let app = appsProvider.availableApps.first(where: {
            $0.name.lowercased() == appName.lowercased()
        }) {
            #if DEBUG
                print("Иконка для '\(appName)': \(app.icon)")
            #endif
            return app.icon
        }

        #if DEBUG
            print("Иконка не найдена для '\(appName)', используем 'app.fill'")
        #endif
        return "app.fill"
    }
    
    private func saveToKeychain(key: String, value: String) {
        if !KeychainManager.save(key: key, value: value) {
            print("Не удалось сохранить '\(key)' в Keychain")
        }
    }
    
    func saveCheatProofData() {
        let totalMinutes = appUsageMinutes.values.reduce(0, +)
        saveToKeychain(key: "anti_cheat_total_minutes", value: String(totalMinutes))
        
        if let weeklyData = try? JSONEncoder().encode(weeklyUsage),
           let weeklyString = String(data: weeklyData, encoding: .utf8) {
            saveToKeychain(key: "anti_cheat_weekly_usage", value: weeklyString)
        }
        
        if let appData = try? JSONEncoder().encode(appUsageMinutes),
           let appString = String(data: appData, encoding: .utf8) {
            saveToKeychain(key: "anti_cheat_app_usage", value: appString)
        }
        
        saveToKeychain(key: "anti_cheat_is_returning_user", value: "true")
        
        #if DEBUG
        print("🔒 Anti-Cheat: Данные сохранены в Keychain (всего: \(totalMinutes) мин)")
        #endif
    }
    
    func checkForCheatAttempt() {
        guard KeychainManager.load(key: "anti_cheat_is_returning_user") == "true" else {
            #if DEBUG
            print("Первый запуск приложения, проверка не нужна")
            #endif
            return
        }
        
        guard let savedTotalStr = KeychainManager.load(key: "anti_cheat_total_minutes"),
              let savedTotal = Int(savedTotalStr) else {
            #if DEBUG
            print("Нет данных в Keychain для проверки")
            #endif
            return
        }
        
        let currentTotal = appUsageMinutes.values.reduce(0, +)
        
        if savedTotal > currentTotal {
            #if DEBUG
            print("ОБНАРУЖЕНА ПОПЫТКА СБРОСА!")
            print("   В памяти: \(currentTotal) мин")
            print("   В Keychain: \(savedTotal) мин")
            print("   Восстанавливаем данные...")
            #endif
            
            if let weeklyString = KeychainManager.load(key: "anti_cheat_weekly_usage"),
               let weeklyData = weeklyString.data(using: .utf8),
               let restoredWeekly = try? JSONDecoder().decode([Int].self, from: weeklyData) {
                self.weeklyUsage = restoredWeekly
            }
            
            if let appString = KeychainManager.load(key: "anti_cheat_app_usage"),
               let appData = appString.data(using: .utf8),
               let restoredApps = try? JSONDecoder().decode([String: Int].self, from: appData) {
                self.appUsageMinutes = restoredApps
            }
            
            #if DEBUG
            print("Данные успешно восстановлены из Keychain")
            #endif
        } else {
            #if DEBUG
            print("Проверка пройдена: данные в порядке")
            #endif
        }
    }

    enum ListType {
        case allowed, blocked
    }
}

struct WeekDayData: Identifiable {
    let id = UUID()
    let day: String
    let minutes: Int
    let isToday: Bool
}
