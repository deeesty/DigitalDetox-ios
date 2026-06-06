import SwiftUI

// MARK: - Главный View
struct DetoxView: View {
    @ObservedObject var screenTimeManager: ScreenTimeManager
    @ObservedObject var fsm: DetoxStateMachine
    @ObservedObject var locationManager: LocationManager
    @StateObject private var timerManager = TimerManager()
    
    @ObservedObject var motionManager: MotionManager
    
    @State private var inputMinutes: String = ""
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var showBlockedAppAlert = false
    @State private var selectedBlockedApp: String?
    
    @State private var isSimulatingActivity: Bool = false
    
    var body: some View {
         NavigationView {
             mainContent
         }
         .navigationTitle("Сессия активности")
         .alert("Лимит времени истек", isPresented: $timerManager.showAlert) {
             timerAlertButtons
         } message: {
             Text("Вы уже \(timerManager.totalMinutes) минут используете телефон. Хотите продолжить?")
         }
         .onChange(of: timerManager.isBlocked) { handleBlockChange($0) }
         .onChange(of: scenePhase) { _ in
             if scenePhase == .active {
                 timerManager.checkBackgroundExpiration()
             }
         }
         .fullScreenCover(isPresented: $timerManager.isBlocked) {
             BlockedScreenView(
                 totalMinutes: timerManager.totalMinutes,
                 usageLog: timerManager.appUsageLog,
                 getIcon: screenTimeManager.getAppIcon,
                 onUnblock: {
                     timerManager.unblock()
                     inputMinutes = ""
                 }
             )
             .interactiveDismissDisabled()
         }
         .alert("Приложение заблокировано", isPresented: $showBlockedAppAlert) {
             Button("Разрешить приложение") {
                 if let app = selectedBlockedApp {
                     screenTimeManager.removeApp(fromList: .blocked, mode: fsm.currentMode, appName: app)
                     screenTimeManager.addApp(toList: .allowed, mode: fsm.currentMode, appName: app)
                 }
             }
             Button("ОК", role: .cancel) { }
         } message: {
             if let app = selectedBlockedApp {
                 Text("\(app) заблокировано в режиме \"\(fsm.currentMode.displayName)\". Хотите разрешить его?")
             }
         }
         .onReceive(locationManager.$currentSpeed) { speed in
             var detectedActivity = "Низкая"
             
             if isSimulatingActivity {
                 detectedActivity = "В движении"
             } else {
                 if speed > 1.5 {
                     detectedActivity = "В движении"
                 } else if speed > 0.5 {
                     detectedActivity = "Ходьба"
                 } else {
                     detectedActivity = "Низкая"
                 }
             }
             
             let finalSpeed = isSimulatingActivity ? 5.0 : speed
             
             fsm.evaluateRealTimeMode(
                 location: locationManager.currentZone,
                 activityLevel: detectedActivity,
                 speed: finalSpeed
             )
             
             #if DEBUG
             print("📍 Скорость: \(speed) м/с | Активность: \(detectedActivity) | Зона: \(locationManager.currentZone)")
             #endif
         }
         .onTapGesture(count: 3) {
             withAnimation {
                 isSimulatingActivity.toggle()
             }
             print(isSimulatingActivity ? "СИМУЛЯЦИЯ АКТИВНОСТИ ВКЛ" : "СИМУЛЯЦИЯ АКТИВНОСТИ ВЫКЛ")
         }
     }
    
    // MARK: - Вынесенные части главного экрана
    private var mainContent: some View {
        ScrollView {
            VStack(spacing: 25) {
                headerSection
                inputSection
                StartDetoxButton(
                    isRunning: timerManager.isRunning,
                    isValid: isValidInput,
                    onStart: startDetox,
                    onStop: {
                        timerManager.finishSessionAndSave {
                            for (appName, minutes) in timerManager.appUsageLog {
                                screenTimeManager.simulateAppUsage(appName: appName, minutes: minutes)
                            }
                        }
                    }
                )
                
                if timerManager.isRunning {
                    activeTimerSection
                }
                
                Spacer()
            }
            .padding()
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("Режим экранной активности")
                .font(.title2).bold()
            Text("Текущий режим: \(fsm.currentMode.displayName)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.top)
    }
    
    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Установите лимит времени:")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            HStack {
                TextField("Минуты", text: $inputMinutes)
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 120)
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Готово") { hideKeyboard() }
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                        }
                    }
                
                Text("мин").foregroundColor(.secondary)
            }
            
            if let mins = Int(inputMinutes), !(1...1380).contains(mins) {
                Text("Введите число от 1 до 1380 минут")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding(.horizontal)
    }
    
    private var activeTimerSection: some View {
        VStack(spacing: 15) {
            timerDisplay
            ActiveAppIndicatorView(
                activeApp: timerManager.currentActiveApp,
                getAppIcon: screenTimeManager.getAppIcon
            )
            appSwitcherSection
            sessionStatsSection
        }
        .padding(.horizontal)
    }
    
    private var timerDisplay: some View {
        VStack(spacing: 10) {
            Text(timerManager.formattedTime)
                .font(.system(size: 60, weight: .bold, design: .monospaced))
                .foregroundColor(timerManager.timeLeft < 60 ? .red : .primary)
            Text("осталось до блокировки")
                .foregroundColor(.secondary)
        }
    }
    
    private var appSwitcherSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Использование приложений:")
                .font(.subheadline)
                .foregroundColor(.secondary)
            AppSwitchGrid(
                title: "Заблокированные",
                apps: screenTimeManager.getBlockedApps(for: fsm.currentMode),
                color: .red,
                currentApp: timerManager.currentActiveApp,
                getIcon: screenTimeManager.getAppIcon,
                onSelect: { app in
                    selectedBlockedApp = app
                    showBlockedAppAlert = true
                }
            )
            AppSwitchGrid(
                title: "Разрешённые",
                apps: screenTimeManager.getAllowedApps(for: fsm.currentMode),
                color: .green,
                currentApp: timerManager.currentActiveApp,
                getIcon: screenTimeManager.getAppIcon,
                onSelect: { timerManager.switchToApp(appName: $0) }
            )
        }
    }
    
    private var sessionStatsSection: some View {
        Group {
            if !timerManager.appUsageLog.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Время в приложениях (эта сессия):")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    ForEach(timerManager.appUsageLog.sorted(by: { $0.value > $1.value }), id: \.key) { app, minutes in
                        AppUsageRow(
                            appName: app,
                            minutes: minutes,
                            icon: screenTimeManager.getAppIcon(for: app),
                            isBlocked: screenTimeManager.isAppBlocked(app)
                        )
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
        }
    }
    
    private var blockedOverlay: some View {
        Group {
            if timerManager.isBlocked {
                BlockedScreenView(
                    totalMinutes: timerManager.totalMinutes,
                    usageLog: timerManager.appUsageLog,
                    getIcon: screenTimeManager.getAppIcon,
                    onUnblock: {
                        timerManager.unblock()
                        inputMinutes = ""
                    }
                )
            }
        }
    }
        
    @ViewBuilder
    private var timerAlertButtons: some View {
        Button("Продолжить") { timerManager.continueUsing() }
        Button("Отложить на 10 мин") { timerManager.snooze() }
        Button("Заблокировать", role: .destructive) { timerManager.closeApp() }
        Button("Сбросить", role: .cancel)  {
            timerManager.resetTimer()
        }
    }
    
    // MARK: - Логика
    
    private func handleBlockChange(_ isBlocked: Bool) {
        if isBlocked {
            for (appName, minutes) in timerManager.appUsageLog {
                screenTimeManager.simulateAppUsage(appName: appName, minutes: minutes)
            }
        }
    }
    
    private func handleScenePhaseChange(_ phase: ScenePhase) {
        if phase == .active {
            timerManager.refreshTimeLeft()
        }
    }
    
    private var isValidInput: Bool {
        if let mins = Int(inputMinutes) {
            return (1...1380).contains(mins)
        }
        return false
    }
    
    private func startDetox() {
        if let mins = Int(inputMinutes), (1...1380).contains(mins) {
            hideKeyboard()
            timerManager.startTimer(minutes: mins)
        }
    }
}

// MARK: - Компонент сетки переключения приложений
struct AppSwitchGrid: View {
    let title: String
    let apps: [String]
    let color: Color
    let currentApp: String?
    let getIcon: (String) -> String
    let onSelect: (String) -> Void
    
    var body: some View {
        if !apps.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(color)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 8) {
                    ForEach(apps, id: \.self) { app in
                        let iconName = getIcon(app)
                        AppSwitchButton(
                            appName: app,
                            iconName: iconName,
                            isActive: currentApp == app,
                            color: color
                        ) {
                            onSelect(app)
                        }
                        .onAppear {
                            #if DEBUG
                            print("Отрисовка кнопки: \(app) -> иконка: \(iconName)")
                            #endif
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Строка статистики использования
struct AppUsageRow: View {
    let appName: String
    let minutes: Int
    let icon: String
    let isBlocked: Bool
    
    var body: some View {
        HStack {
            Image(systemName: icon.isEmpty ? "app.fill" : icon)
                .foregroundColor(.blue)
                .frame(width: 20)
            Text(appName).font(.caption)
            Spacer()
            Text("\(minutes) мин")
                .font(.caption)
                .foregroundColor(isBlocked ? .red : .green)
        }
    }
}

// MARK: - Экран полной блокировки (неразрывный)
struct BlockedScreenView: View {
    let totalMinutes: Int
    let usageLog: [String: Int]
    let getIcon: (String) -> String
    let onUnblock: () -> Void
    
    var body: some View {
        Color.black
            .ignoresSafeArea()
            .overlay(
                VStack(spacing: 25) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                        .padding(.top, 40)
                    Text("Экран заблокирован")
                        .font(.title).bold()
                        .foregroundColor(.white)
                    Text("Вы установили лимит на \(totalMinutes) мин.\nСессия завершена.")
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    if !usageLog.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Статистика сессии:")
                                .font(.headline)
                                .foregroundColor(.white.opacity(0.9))
                            
                            ForEach(usageLog.sorted(by: { $0.value > $1.value }), id: \.key) { app, minutes in
                                HStack {
                                    Image(systemName: getIcon(app).isEmpty ? "app.fill" : getIcon(app))
                                        .foregroundColor(.white.opacity(0.7))
                                        .frame(width: 20)
                                    Text(app)
                                        .font(.subheadline)
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text("\(minutes) мин")
                                        .font(.subheadline)
                                        .foregroundColor(.white.opacity(0.7))
                                }
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                    Spacer()
                    Button(action: onUnblock) {
                        HStack {
                            Image(systemName: "lock.open.fill")
                            Text("Разблокировать")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.white)
                        .foregroundColor(.black)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 50)
                }
            )
    }
}

// MARK: - Кнопка Запуск / Сброс
struct StartDetoxButton: View {
    let isRunning: Bool
    let isValid: Bool
    let onStart: () -> Void
    let onStop: () -> Void
    
    var body: some View {
        Button(action: {
            if isRunning {
                onStop()
            } else {
                onStart()
            }
        }) {
            HStack {
                Image(systemName: isRunning ? "xmark.circle.fill" : "play.circle.fill")
                    .font(.title3)
                Text(isRunning ? "Сбросить таймер" : "Запустить сессию")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(buttonBackground)
            .foregroundColor(.white)
            .cornerRadius(10)
        }
        .disabled(!isRunning && !isValid)
        .padding(.horizontal)
        .animation(.easeInOut(duration: 0.2), value: isRunning)
    }
    
    private var buttonBackground: Color {
        if isRunning { return .red }
        return isValid ? .blue : .gray
    }
}

// MARK: - Кнопка переключения приложения
struct AppSwitchButton: View {
    let appName: String
    let iconName: String
    let isActive: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: validIconName)
                    .font(.title2)
                    .frame(width: 30, height: 30)
                
                Text(appName)
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(isActive ? color : Color(.systemGray5))
            .foregroundColor(isActive ? .white : .primary)
            .cornerRadius(8)
        }
    }
    
    private var validIconName: String {
        let validIcons = [
            "app.fill", "safari.fill", "message.fill", "envelope.fill", "phone.fill",
            "play.rectangle.fill", "music.note", "camera.fill", "v.circle.fill",
            "paperplane.fill", "phone.bubble.left.fill", "map.fill", "photo.fill",
            "clock.fill", "plus.forwardslash.minus", "heart.fill", "gearshape.fill",
            "note.text", "folder.fill", "bag.fill", "mic.fill"
        ]
        
        if iconName.isEmpty { return "app.fill" }
        if validIcons.contains(iconName) { return iconName }
        
        return iconName.isEmpty ? "app.fill" : iconName
    }
}

// MARK: - Индикатор активного приложения
struct ActiveAppIndicatorView: View {
    let activeApp: String?
    let getAppIcon: (String) -> String
    
    var body: some View {
        VStack(spacing: 10) {
            if let app = activeApp {
                HStack {
                    Image(systemName: getAppIcon(app))
                        .foregroundColor(.blue)
                    Text("Сейчас в: \(app)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("Выберите приложение, которое вы сейчас используете")
                    .font(.caption)
                    .foregroundColor(.orange)
                    .padding(.top, 5)
            }
        }
        .padding(.top)
    }
}

// MARK: - Расширение для скрытия клавиатуры
extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}
