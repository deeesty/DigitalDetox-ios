import SwiftUI

struct ContentView: View {
    @StateObject private var screenTimeManager = ScreenTimeManager()
    @StateObject private var fsm = DetoxStateMachine()
    @StateObject private var locationManager = LocationManager()
    @StateObject private var motionManager = MotionManager()
    
    @StateObject private var notificationsVM: SmartNotificationsViewModel
    
    init() {
        let fsmInstance = DetoxStateMachine()
        let locInstance = LocationManager()
        let motInstance = MotionManager()
        
        _fsm = StateObject(wrappedValue: fsmInstance)
        _locationManager = StateObject(wrappedValue: locInstance)
        _motionManager = StateObject(wrappedValue: motInstance)
        _notificationsVM = StateObject(wrappedValue: SmartNotificationsViewModel(
            fsm: fsmInstance,
            locationManager: locInstance,
            motionManager: motInstance
        ))
    }
    
    var body: some View {
        ContentTabView(
            screenTimeManager: screenTimeManager,
            fsm: fsm,
            locationManager: locationManager,
            motionManager: motionManager,
            notificationsVM: notificationsVM
        )
        .tint(.blue)
        .onAppear {
            initializeDeviceIdentity()
            screenTimeManager.checkForCheatAttempt()
            
            motionManager.locationManager = locationManager
            motionManager.requestPermissionAndStart()
            locationManager.requestPermission()
        }
    }
    
    private func initializeDeviceIdentity() {
        let deviceIDKey = "digital_detox_unique_device_id"
        if KeychainManager.load(key: deviceIDKey) == nil {
            let newID = UUID().uuidString
            _ = KeychainManager.save(key: deviceIDKey, value: newID)
        }
    }
}

struct ContentTabView: View {
    @ObservedObject var screenTimeManager: ScreenTimeManager
    @ObservedObject var fsm: DetoxStateMachine
    @ObservedObject var locationManager: LocationManager
    @ObservedObject var motionManager: MotionManager
    @ObservedObject var notificationsVM: SmartNotificationsViewModel
    
    var body: some View {
        TabView {
            DetoxView(
                screenTimeManager: screenTimeManager,
                fsm: fsm,
                locationManager: locationManager,
                motionManager: motionManager
            )
            .tabItem { Label("Детокс", systemImage: "timer") }
            
            AnalyticsView(screenTimeManager: screenTimeManager)
                .tabItem { Label("Аналитика", systemImage: "chart.bar.fill") }
            
            RulesSettingsView(
                screenTimeManager: screenTimeManager,
                fsm: fsm,
                locationManager: locationManager,
                motionManager: motionManager
            )
            .tabItem { Label("Правила", systemImage: "gearshape.fill") }
            
            SmartNotificationsView(vm: notificationsVM)
                .tabItem { Label("Уведомления", systemImage: "bell.badge.fill") }
        }
    }
}
