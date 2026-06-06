import Foundation
import HealthKit

class HealthKitManager {
    let healthStore = HKHealthStore()
    
    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }
    
    func requestPermissions(completion: @escaping (Bool) -> Void) {
        print("[HealthKit] Начинаем запрос прав...")
        
        guard isAvailable else {
            print("[HealthKit] HealthKit недоступен на этом устройстве/симуляторе")
            completion(false)
            return
        }
        
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            print("[HealthKit] Не удалось найти тип SleepAnalysis")
            completion(false)
            return
        }
        
        let statusBefore = healthStore.authorizationStatus(for: sleepType)
        print("[HealthKit] Статус ДО запроса: \(statusBefore.rawValue)")
        
        let typesToRead: Set = [sleepType]
        
        healthStore.requestAuthorization(toShare: nil, read: typesToRead) { success, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("[HealthKit] Ошибка при запросе прав: \(error.localizedDescription)")
                }
                
                let statusAfter = self.healthStore.authorizationStatus(for: sleepType)
                print("[HealthKit] Статус ПОСЛЕ запроса: \(statusAfter.rawValue) (Успех: \(success))")
                
                completion(success)
            }
        }
    }
    
    func getAverageSleepTime(completion: @escaping (Result<String, Error>) -> Void) {
        print("[HealthKit] Запуск получения данных о сне...")
        
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            print("[HealthKit] Ошибка: Не удалось получить тип HKCategoryTypeIdentifierSleepAnalysis")
            completion(.failure(NSError(domain: "HealthKit", code: -1, userInfo: [NSLocalizedDescriptionKey: "Тип данных сна недоступен"])))
            return
        }
        print("[HealthKit] Тип данных сна получен успешно")
        
        let calendar = Calendar.current
        
        guard let startDate = calendar.date(byAdding: .day, value: -30, to: Date()) else {
            print("[HealthKit] Ошибка календаря при расчете даты начала")
            completion(.failure(NSError(domain: "Calendar", code: -1)))
            return
        }
        print("[HealthKit] Диапазон поиска: от \(startDate) до \(Date())")
        
        let predicate = HKQuery.predicateForSamples(
            withStart: startDate,
            end: Date(),
            options: .strictStartDate
        )
        
        print("[HealthKit] Выполнение HKSampleQuery...")
        
        let query = HKSampleQuery(
            sampleType: sleepType,
            predicate: predicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: nil
        ) { _, samples, error in
            
            if let error = error {
                print("[HealthKit] Ошибка выполнения запроса: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }
            
            print("[HealthKit] Получено ответов от HealthKit: \(samples?.count ?? 0)")
            
            guard let rawSamples = samples as? [HKCategorySample] else {
                print("[HealthKit] Ошибка приведения типов: не удалось преобразовать в HKCategorySample")
                completion(.failure(NSError(domain: "CastError", code: -1)))
                return
            }
            
            if rawSamples.isEmpty {
                print("[HealthKit] Массив данных пуст. Проверьте, ввели ли вы сон в приложение 'Здоровье' за последние 30 дней.")
                completion(.failure(NSError(domain: "NoData", code: -1, userInfo: [NSLocalizedDescriptionKey: "Нет данных о сне за последние 30 дней"])))
                return
            }
            
            print("[HealthKit] Начинаем анализ \(rawSamples.count) записей:")
            
            var validSamples: [HKCategorySample] = []
            
            for (index, sample) in rawSamples.enumerated() {
                let startHour = calendar.component(.hour, from: sample.startDate)
                let startMinute = calendar.component(.minute, from: sample.startDate)
                
                let typeName: String
                switch sample.value {
                case HKCategoryValueSleepAnalysis.inBed.rawValue: typeName = "InBed"
                case HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue: typeName = "Asleep"
                case HKCategoryValueSleepAnalysis.awake.rawValue: typeName = "Awake"
                default: typeName = "Unknown(\(sample.value))"
                }
                
                print("   [\((index)+1)] \(typeName): \(startHour):\(String(format: "%02d", startMinute)) (Длительность: \(Int(sample.endDate.timeIntervalSince(sample.startDate)/60)) мин)")
                
                if sample.value == HKCategoryValueSleepAnalysis.inBed.rawValue ||
                    sample.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue {
                    validSamples.append(sample)
                }
            }
            
            if validSamples.isEmpty {
                print("[HealthKit] Найдены записи, но все они помечены как 'Awake' (Бодрствование).")
                completion(.failure(NSError(domain: "NoSleepData", code: -1, userInfo: [NSLocalizedDescriptionKey: "Нет записей именно о сне"])))
                return
            }
            
            var totalMinutes: Double = 0
            for sample in validSamples {
                let hour = Double(calendar.component(.hour, from: sample.startDate))
                let minute = Double(calendar.component(.minute, from: sample.startDate))
                totalMinutes += hour * 60 + minute
            }
            
            let avgMinutes = totalMinutes / Double(validSamples.count)
            let hours = Int(avgMinutes) / 60
            let minutes = Int(avgMinutes) % 60
            let formatted = String(format: "%02d:%02d", hours, minutes)
            
            print("[HealthKit] Успех! Рассчитано среднее время засыпания: \(formatted) (на основе \(validSamples.count) записей)")
            completion(.success(formatted))
        }
        
        healthStore.execute(query)
    }
    
    func checkCurrentAuthorizationStatus() -> Bool {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            print("[Check] Не удалось получить тип SleepAnalysis")
            return false
        }
        
        let status = healthStore.authorizationStatus(for: sleepType)
        let isAuthorized = status == .sharingAuthorized
        
        if !isAuthorized {
            print("[Check] Статус HealthKit: \(status.rawValue) (0=NotDetermined, 1=Denied, 2=Authorized)")
        }
        
        return isAuthorized
    }
}
