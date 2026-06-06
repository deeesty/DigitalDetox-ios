import Foundation
import HealthKit
import UserNotifications
import SwiftUI
import Combine

class SmartNotificationsViewModel: ObservableObject {
    
    @Published var isHealthAuthorized: Bool = false
        @Published var isNotificationAuthorized: Bool = false
        @Published var averageSleepTime: String = "—"
        @Published var scheduledReminderTime: String = "—"
        @Published var statusMessage: String = "Нажмите «Настроить», чтобы начать"
        
        private let healthManager = HealthKitManager()
        private let notificationManager = NotificationManager()
        
        weak var fsm: DetoxStateMachine?
        weak var locationManager: LocationManager?
        weak var motionManager: MotionManager?
        
        private let defaults = UserDefaults.standard
        private let keySleepTime = "savedSleepTime"
        private let keyReminderTime = "savedReminderTime"
        private let keyIsManual = "isManualSleepTime"
        private var hasEverBeenAuthorized: Bool = false
        
        init(fsm: DetoxStateMachine? = nil, locationManager: LocationManager? = nil, motionManager: MotionManager? = nil) {
            self.fsm = fsm
            self.locationManager = locationManager
            self.motionManager = motionManager
            
            loadSavedData()
            checkStatusOnly()
            
            NotificationCenter.default.addObserver(forName: NSNotification.Name("ActivateSleepModeFromNotification"), object: nil, queue: .main) { _ in
                self.handleSleepNotificationTap()
            }
        }
    
    func checkStatusOnly() {
        let currentSystemStatus = healthManager.checkCurrentAuthorizationStatus()

        if currentSystemStatus || hasEverBeenAuthorized {
            isHealthAuthorized = true
            
            if currentSystemStatus {
                hasEverBeenAuthorized = true
            }
            
            if averageSleepTime == "—" && !statusMessage.contains("Ошибка") && !statusMessage.contains("сброшены") {
                 updateBaseStatusMessage()
            }
        } else {
            isHealthAuthorized = false
            statusMessage = "Доступ к HealthKit не предоставлен."
        }
        
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isNotificationAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }
    
    private func updateBaseStatusMessage() {
        if defaults.bool(forKey: keyIsManual) {
            statusMessage = "Используется ручное время сна."
        } else if averageSleepTime != "—" {
            statusMessage = "HealthKit подключен. Данные актуальны."
        } else {
            statusMessage = "HealthKit подключен. Нажмите «Обновить»."
        }
    }
    
    func setupAll() {
        if isHealthAuthorized {
            analyzeSleep()
        } else {
            requestHealthKit()
        }
    }
    
    private func requestHealthKit() {
        healthManager.requestPermissions { [weak self] success in
            DispatchQueue.main.async {
                self?.isHealthAuthorized = success
                if success {
                    self?.hasEverBeenAuthorized = true
                    self?.statusMessage = "Права получены. Анализируем сон..."
                    self?.analyzeSleep()
                } else {
                    self?.statusMessage = "Доступ к HealthKit запрещен."
                }
            }
        }
    }
    
    private func analyzeSleep() {
        if defaults.bool(forKey: keyIsManual) {
            statusMessage = "Используется ручное время. Сбросьте данные для авто-анализа."
            return
        }

        statusMessage = "Загрузка данных из HealthKit..."

        healthManager.getAverageSleepTime { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let timeString):
                    self?.averageSleepTime = timeString
                    self?.statusMessage = "Среднее время засыпания: \(timeString)"
                    
                    self?.saveData(sleepTime: timeString, isManual: false)
                    self?.scheduleSmartReminder(sleepTime: timeString)
                    
                case .failure(let error):
                    if self?.averageSleepTime == "—" {
                        self?.statusMessage = "Нет данных: \(error.localizedDescription)"
                    } else {
                        self?.statusMessage = "Не удалось обновить (используются сохраненные данные)"
                    }
                }
            }
        }
    }
    
    func setManualSleepTime(hour: Int, minute: Int) {
        let timeString = String(format: "%02d:%02d", hour, minute)
        self.averageSleepTime = timeString
        self.statusMessage = "Установлено вручную: \(timeString)"
        
        saveData(sleepTime: timeString, isManual: true)
        scheduleSmartReminder(sleepTime: timeString)
    }
    
    func resetData() {
        defaults.removeObject(forKey: keySleepTime)
        defaults.removeObject(forKey: keyReminderTime)
        defaults.removeObject(forKey: keyIsManual)
        
        self.averageSleepTime = "—"
        self.scheduledReminderTime = "—"
        self.statusMessage = "Данные сброшены."
        
        notificationManager.cancelAll()
        checkStatusOnly()
    }
    
    private func scheduleSmartReminder(sleepTime: String) {
        let components = sleepTime.split(separator: ":")
        guard components.count == 2,
              let hour = Int(components[0]),
              let minute = Int(components[1]) else { return }
        
        var reminderMinute = minute - 30
        var reminderHour = hour
        
        if reminderMinute < 0 {
            reminderMinute += 60
            reminderHour -= 1
        }
        if reminderHour < 0 { reminderHour += 24 }
        
        let finalTimeStr = String(format: "%02d:%02d", reminderHour, reminderMinute)
        self.scheduledReminderTime = finalTimeStr
        defaults.set(finalTimeStr, forKey: keyReminderTime)
        
        notificationManager.requestAuthorization { [weak self] granted in
            DispatchQueue.main.async {
                self?.isNotificationAuthorized = granted
                if granted {
                    self?.notificationManager.scheduleSleepReminder(
                        atHour: reminderHour,
                        minute: reminderMinute,
                        sleepTimeStr: sleepTime
                    ) { success in }
                }
            }
        }
    }
    
    private func saveData(sleepTime: String, isManual: Bool) {
        defaults.set(sleepTime, forKey: keySleepTime)
        defaults.set(isManual, forKey: keyIsManual)
    }
    
    private func loadSavedData() {
        if let savedSleep = defaults.string(forKey: keySleepTime) {
            self.averageSleepTime = savedSleep
        }
        if let savedReminder = defaults.string(forKey: keyReminderTime) {
            self.scheduledReminderTime = savedReminder
        }
    }
    
    private func handleSleepNotificationTap() {
        guard let fsm = self.fsm else {
            print("Ошибка: FSM не передан в ViewModel")
            return
        }
        
        print("Активация режима СОН через уведомление")
        
        fsm.toggleML(true)
        fsm.setModeManually(.sleep)
        fsm.lastInputData = "Режим активирован автоматически по умному уведомлению перед сном."
        
        self.statusMessage = "Режим 'Сон' активирован. ИИ отключен."
    }
}
