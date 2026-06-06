import Foundation
import SwiftUI
import Combine
import UserNotifications

class TimerManager: ObservableObject {
    @Published var timeLeft: Int = 0
    @Published var isRunning: Bool = false
    @Published var showAlert: Bool = false
    @Published var isBlocked: Bool = false
    
    @Published var currentActiveApp: String? = nil
    private var appUsageSeconds: [String: Int] = [:]
    
    var totalMinutes: Int = 0
    private var endTime: Date?
    private var timer: Timer?
    private var activeAppStartTime: Date?
    
    private let notificationId = "detox_timer_expired"
    
    // MARK: - Вычисляемое свойство для UI
    var appUsageLog: [String: Int] {
        appUsageSeconds.mapValues { seconds in
            max(1, (seconds + 30) / 60)
        }
    }
    
    // MARK: - Запуск таймера
    func startTimer(minutes: Int) {
        stopTimer()
        totalMinutes = minutes
        
        let secondsToAdd = Double(minutes * 60)
        self.endTime = Date().addingTimeInterval(secondsToAdd)
        self.isRunning = true
                
        scheduleBackgroundNotification(minutes: minutes)
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateTimeLeft()
        }
        
        updateTimeLeft()
    }
    
    // MARK: - Уведомления
    private func scheduleBackgroundNotification(minutes: Int) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            
            let content = UNMutableNotificationContent()
            content.title = "Лимит времени истек!"
            content.body = "Вы использовали телефон \(self.totalMinutes) мин. Вернитесь в DigitalDetox."
            content.sound = .default
            
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: TimeInterval(minutes * 60),
                repeats: false
            )
            
            let request = UNNotificationRequest(
                identifier: self.notificationId,
                content: content,
                trigger: trigger
            )
            
            center.removePendingNotificationRequests(withIdentifiers: [self.notificationId])
            center.add(request)
        }
    }
    
    private func cancelBackgroundNotification() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [notificationId])
    }
    
    // MARK: - Переключение приложения
    func switchToApp(appName: String) {
        guard isRunning else { return }
        finalizeCurrentApp()
        currentActiveApp = appName
        activeAppStartTime = Date()
    }
    
    // MARK: - Обновление таймера
    func refreshTimeLeft() {
        updateTimeLeft()
    }
    
    private func updateTimeLeft() {
        guard let endTime = self.endTime else { return }
        let now = Date()
        
        if now >= endTime {
            finalizeCurrentApp()
            self.timeLeft = 0
            self.showAlert = true
            self.stopTimer()
            cancelBackgroundNotification()
        } else {
            self.timeLeft = Int(endTime.timeIntervalSince(now))
        }
    }
    
    func checkBackgroundExpiration() {
        guard isRunning, let endTime = endTime else { return }
        if Date() >= endTime {
            finalizeCurrentApp()
            timeLeft = 0
            showAlert = true
            stopTimer()
            cancelBackgroundNotification()
        } else {
            timeLeft = Int(endTime.timeIntervalSince(Date()))
        }
    }
    
    private func finalizeCurrentApp() {
        if let currentApp = currentActiveApp, let startTime = activeAppStartTime {
            let secondsSpent = Int(Date().timeIntervalSince(startTime))
            if secondsSpent > 0 {
                appUsageSeconds[currentApp, default: 0] += secondsSpent
            }
        }
        activeAppStartTime = nil
    }
    
    // MARK: - Остановка (внутренняя)
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        endTime = nil
    }
    
    func resetTimer() {
        stopTimer()
        cancelBackgroundNotification()
        
        timeLeft = 0
        totalMinutes = 0
        isRunning = false
        isBlocked = false
        showAlert = false
        currentActiveApp = nil
        activeAppStartTime = nil
        appUsageSeconds = [:]
    }
    
    // MARK: - КНОПКА СТОП: Сохраняет статистику и сбрасывает всё
    func cancelTimer() {
        finalizeCurrentApp()
        
        stopTimer()
        cancelBackgroundNotification()
        isBlocked = false
        showAlert = false
        currentActiveApp = nil
        activeAppStartTime = nil
    }
    
    func finishSessionAndSave(saveAction: () -> Void) {
        finalizeCurrentApp()
        saveAction()
        stopTimer()
        cancelBackgroundNotification()
        isBlocked = false
        showAlert = false
        currentActiveApp = nil
        activeAppStartTime = nil
        appUsageSeconds = [:]
    }
    
    // MARK: - Продолжить (суммирует время)
    func continueUsing() {
        showAlert = false
        isBlocked = false
        startTimer(minutes: totalMinutes)
    }
    
    func snooze() {
        showAlert = false
        isBlocked = false
        startTimer(minutes: 10)
    }
    
    func closeApp() {
        showAlert = false
        isBlocked = true
        finalizeCurrentApp()
        stopTimer()
        cancelBackgroundNotification()
    }
    
    func unblock() {
        isBlocked = false
        currentActiveApp = nil
        activeAppStartTime = nil
        appUsageSeconds = [:]
    }
    
    var formattedTime: String {
        let minutes = timeLeft / 60
        let seconds = timeLeft % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
