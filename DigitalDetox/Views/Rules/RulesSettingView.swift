import SwiftUI
import CoreMotion
import Combine

struct RulesSettingsView: View {
    @ObservedObject var screenTimeManager: ScreenTimeManager
    @ObservedObject var fsm: DetoxStateMachine
    
    @ObservedObject var locationManager: LocationManager
    @ObservedObject var motionManager: MotionManager
    
    @State private var newAppName: String = ""
    @State private var showAppPicker = false
    @State private var showHomePicker = false
    @State private var showWorkPicker = false
    @State private var showMotionSettingsAlert = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: HStack {
                    Image(systemName: "brain.head.profile")
                        .foregroundColor(.purple)
                    Text("Управление режимом")
                }) {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: Binding(
                            get: { !fsm.isMLDisabled },
                            set: { isEnabled in
                                if isEnabled {
                                    fsm.isMLDisabled = false
                                    fsm.isManuallySelected = false
                                    updateModeFromSensors()
                                } else {
                                    fsm.isMLDisabled = true
                                    fsm.isManuallySelected = true
                                }
                            }
                        )) {
                            Text(fsm.isMLDisabled ? "Включить ИИ" : "Отключить ИИ")
                                .fontWeight(.medium)
                        }
                        .tint(.blue)
                        
                        HStack {
                            Image(systemName: fsm.currentMode.icon)
                                .foregroundColor(.blue)
                                .font(.title2)
                            
                            Picker("Сейчас я:", selection: Binding(
                                get: { fsm.currentMode },
                                set: { newValue in
                                    fsm.setModeManually(newValue)
                                }
                            )) {
                                ForEach(DetoxMode.allCases) { mode in
                                    Text(mode.displayName).tag(mode)
                                }
                            }
                            .pickerStyle(.menu)
                            
                            Spacer()
                            
                            if fsm.isMLDisabled {
                                Text("(ИИ выкл)")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            } else if fsm.isManuallySelected {
                                Text("(Вручную)")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            } else {
                                Text("(Авто)")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    
                    DisclosureGroup("Почему выбран этот режим?") {
                        Text(fsm.lastInputData)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.secondary)
                            .padding(.top, 4)
                    }
                }
                
                Section(header: HStack {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .foregroundColor(.blue)
                    Text("Датчики и Геолокация")
                }) {
                    Toggle("Использовать геолокацию", isOn: Binding(
                        get: { locationManager.isGeolocationEnabled },
                        set: { locationManager.toggleGeolocation($0) }
                    ))
                    .tint(.blue)
                    
                    if locationManager.isGeolocationEnabled {
                        HStack {
                            Image(systemName: "location.fill")
                                .foregroundColor(locationManager.isAuthorized ? .green : .red)
                            Text("Локация: \(locationManager.currentZone)")
                        }
                    } else {
                        Text("Геолокация отключена")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "figure.walk")
                            .foregroundColor(motionManager.isAuthorized ? .green : .red)
                        Text("Активность: \(motionManager.currentActivity)")
                    }
                    .padding(.top, 4)
                    
                    Button(action: {
                        locationManager.requestPermission()
                        motionManager.requestPermissionAndStart()
                        if locationManager.isAuthorized {
                            locationManager.startUpdating()
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            updateModeFromSensors()
                        }
                    }) {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("Обновить данные и права")
                        }
                        .foregroundColor(.blue)
                    }
                }
                .alert("Доступ к активности запрещен", isPresented: $showMotionSettingsAlert) {
                    Button("Открыть Настройки") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    Button("Отмена", role: .cancel) { }
                } message: {
                    Text("Разрешите доступ в разделе «Движение и фитнес» настроек iPhone.")
                }
                Section(header: HStack {
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundColor(.red)
                    Text("Геозоны (Настройка мест)")
                }) {
                    HStack {
                        VStack(alignment: .leading) {
                            HStack {
                                Image(systemName: "house.fill").foregroundColor(.blue)
                                Text("Дом").font(.subheadline)
                            }
                            Text(locationManager.homeCoordinate != nil ? "Координаты заданы" : "Не задано")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button("Выбрать на карте") { showHomePicker = true }
                            .foregroundColor(.blue)
                    }
                    
                    HStack {
                        VStack(alignment: .leading) {
                            HStack {
                                Image(systemName: "building.2.fill").foregroundColor(.orange)
                                Text("Работа").font(.subheadline)
                            }
                            Text(locationManager.workCoordinate != nil ? "Координаты заданы" : "Не задано")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button("Выбрать на карте") { showWorkPicker = true }
                            .foregroundColor(.blue)
                    }
                }
                .sheet(isPresented: $showHomePicker) {
                    LocationPickerView(
                        title: "Укажите ваш Дом",
                        initialCoordinate: locationManager.homeCoordinate
                    ) { coord in
                        locationManager.saveLocation(type: .home, coordinate: coord)
                    }
                }
                .sheet(isPresented: $showWorkPicker) {
                    LocationPickerView(
                        title: "Укажите вашу Работу",
                        initialCoordinate: locationManager.workCoordinate
                    ) { coord in
                        locationManager.saveLocation(type: .work, coordinate: coord)
                    }
                }
                
                Section(header: HStack {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.green)
                    Text("Добавить приложение для режима '\(fsm.currentMode.displayName)'")
                }) {
                    HStack {
                        TextField("Название (напр. Telegram)", text: $newAppName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                        Button("Добавить") {
                            screenTimeManager.addApp(
                                toList: .blocked,
                                mode: fsm.currentMode,
                                appName: newAppName
                            )
                            newAppName = ""
                            hideKeyboard()
                        }
                        .foregroundColor(.blue)
                        .disabled(newAppName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    
                    Button("Выбрать из системных приложений") {
                        showAppPicker = true
                    }
                    .foregroundColor(.blue)
                }
                
                Section(header: HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Разрешённые (\(screenTimeManager.getAllowedApps(for: fsm.currentMode).count))")
                }) {
                    let allowed = screenTimeManager.getAllowedApps(for: fsm.currentMode)
                    if allowed.isEmpty {
                        Text("Нет разрешённых приложений для этого режима")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(allowed, id: \.self) { app in
                            AppRowView(
                                appName: app,
                                iconName: screenTimeManager.getAppIcon(for: app),
                                category: screenTimeManager.getAppCategory(for: app),
                                onMove: {
                                    screenTimeManager.addApp(toList: .blocked, mode: fsm.currentMode, appName: app)
                                },
                                onDelete: {
                                    screenTimeManager.removeApp(fromList: .allowed, mode: fsm.currentMode, appName: app)
                                }
                            )
                        }
                    }
                }
                
                Section(header: HStack {
                    Image(systemName: "xmark.octagon.fill")
                        .foregroundColor(.red)
                    Text("Заблокированные (\(screenTimeManager.getBlockedApps(for: fsm.currentMode).count))")
                }) {
                    let blocked = screenTimeManager.getBlockedApps(for: fsm.currentMode)
                    if blocked.isEmpty {
                        Text("Нет заблокированных приложений для этого режима")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(blocked, id: \.self) { app in
                            AppRowView(
                                appName: app,
                                iconName: screenTimeManager.getAppIcon(for: app),
                                category: screenTimeManager.getAppCategory(for: app),
                                onMove: {
                                    screenTimeManager.addApp(toList: .allowed, mode: fsm.currentMode, appName: app)
                                },
                                onDelete: {
                                    screenTimeManager.removeApp(fromList: .blocked, mode: fsm.currentMode, appName: app)
                                }
                            )
                        }
                    }
                }
            }
            .navigationTitle("Правила и ML")
            .sheet(isPresented: $showAppPicker) {
                AppPickerSheet(
                    allApps: screenTimeManager.getAllAvailableApps(),
                    currentMode: fsm.currentMode,
                    allowedApps: screenTimeManager.getAllowedApps(for: fsm.currentMode),
                    blockedApps: screenTimeManager.getBlockedApps(for: fsm.currentMode),
                    onSelect: { app, listType in
                        screenTimeManager.addApp(toList: listType, mode: fsm.currentMode, appName: app.name)
                        showAppPicker = false
                    }
                )
            }
            .onAppear {
                locationManager.requestPermission()
                motionManager.requestPermissionAndStart()
            }
            .onChange(of: locationManager.currentZone) { _ in updateModeFromSensors() }
            .onChange(of: motionManager.currentActivity) { _ in updateModeFromSensors() }
        }
    }
    
    private func updateModeFromSensors() {
        if !fsm.isMLDisabled && !fsm.isManuallySelected {
            fsm.evaluateRealTimeMode(
                location: locationManager.currentZone,
                activityLevel: motionManager.currentActivity
            )
        }
    }
}

struct AppRowView: View {
    let appName: String
    let iconName: String
    let category: String
    let onMove: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            Image(systemName: iconName).foregroundColor(.blue).frame(width: 30)
            VStack(alignment: .leading) {
                Text(appName).font(.body)
                Text(category).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            Button(action: onMove) { Image(systemName: "arrow.left.arrow.right").foregroundColor(.orange) }
            Button(action: onDelete) { Image(systemName: "xmark.circle.fill").foregroundColor(.red) }
        }
    }
}

struct AppPickerSheet: View {
    let allApps: [SystemApp]
    let currentMode: DetoxMode
    let allowedApps: [String]
    let blockedApps: [String]
    let onSelect: (SystemApp, ScreenTimeManager.ListType) -> Void
    
    @Environment(\.dismiss) var dismiss
    @State private var selectedListType: ScreenTimeManager.ListType = .blocked
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    Picker("Добавить в:", selection: $selectedListType) {
                        Text("Заблокированные").tag(ScreenTimeManager.ListType.blocked)
                        Text("Разрешённые").tag(ScreenTimeManager.ListType.allowed)
                    }
                    .pickerStyle(.segmented)
                }
                Section(header: Text("Доступные приложения")) {
                    ForEach(allApps) { app in
                        Button(action: { onSelect(app, selectedListType) }) {
                            HStack {
                                Image(systemName: app.icon).foregroundColor(.blue).frame(width: 30)
                                VStack(alignment: .leading) {
                                    Text(app.name).foregroundColor(.primary)
                                    Text(app.category.rawValue).font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                if allowedApps.contains(app.name) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                        .font(.caption)
                                } else if blockedApps.contains(app.name) {
                                    Image(systemName: "xmark.octagon.fill")
                                        .foregroundColor(.red)
                                        .font(.caption)
                                } else {
                                    Image(systemName: "plus.circle.fill").foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Для режима: \(currentMode.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarLeading) { Button("Закрыть") { dismiss() } } }
        }
    }
}
