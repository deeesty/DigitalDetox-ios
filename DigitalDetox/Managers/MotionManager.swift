import Foundation
import CoreMotion
import Combine

class MotionManager: ObservableObject {
    private let manager = CMMotionActivityManager()
    
    @Published var currentActivity: String = "Низкая"
    @Published var isAuthorized: Bool = false
    
    @Published var forceLowActivity: Bool = false
    
    weak var locationManager: LocationManager?
    private var cancellables = Set<AnyCancellable>()
    
    func requestPermissionAndStart() {
        locationManager?.$currentSpeed
            .sink { [weak self] _ in
                self?.updateActivityFromGPS()
            }
            .store(in: &cancellables)
        
        #if targetEnvironment(simulator)
        print("Симулятор: Активность определяется по GPS.")
        self.isAuthorized = true
        return
        #endif
        
        let status = CMMotionActivityManager.authorizationStatus()
        if status == .authorized || status == .notDetermined {
            startRealUpdates()
        } else {
            print("Motion запрещен. Использую GPS.")
            self.isAuthorized = true
        }
    }
    
    private func startRealUpdates() {
        guard CMMotionActivityManager.isActivityAvailable() else {
            print("Датчики недоступны. Переключаюсь на GPS.")
            self.isAuthorized = true
            return
        }
        
        manager.startActivityUpdates(to: OperationQueue.main) { [weak self] activity in
            guard let self = self, let activity = activity else { return }
            DispatchQueue.main.async {
                self.isAuthorized = true
                if activity.stationary { self.currentActivity = "Низкая" }
                else if activity.walking { self.currentActivity = "Ходьба" }
                else if activity.running { self.currentActivity = "Бег" }
                else if activity.automotive { self.currentActivity = "Транспорт" }
                else { self.currentActivity = "Другое" }
            }
        }
    }
    
    func updateActivityFromGPS() {
        if forceLowActivity {
            DispatchQueue.main.async {
                self.currentActivity = "Низкая"
            }
            return
        }
        
        #if targetEnvironment(simulator)
        guard let speed = locationManager?.currentSpeed else { return }
        DispatchQueue.main.async {
            if speed > 1.5 {
                self.currentActivity = "В движении"
            } else if speed > 0.5 {
                self.currentActivity = "Ходьба"
            } else {
                self.currentActivity = "Низкая"
            }
        }
        #endif
    }
}
