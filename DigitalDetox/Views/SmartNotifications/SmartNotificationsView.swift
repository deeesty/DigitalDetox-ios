import SwiftUI
import Foundation
import HealthKit
import UserNotifications

struct SmartNotificationsView: View {
    @ObservedObject var vm: SmartNotificationsViewModel
    
    @State private var showManualInput = false
    @State private var manualDate = Date()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 10) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 60))
                            .foregroundColor(.purple)
                        Text("Умные уведомления")
                            .font(.title).bold()
                        Text("На основе данных о сне и активности")
                            .foregroundColor(.secondary)
                    }
                    .padding(.top)
                    VStack(alignment: .leading, spacing: 10) {
                        statusRow(icon: "heart.text.square.fill",
                                  title: "HealthKit (Сон)",
                                  value: vm.isHealthAuthorized ? "Подключен" : "Не подключен",
                                  color: vm.isHealthAuthorized ? .green : .red)
                        
                        statusRow(icon: "bell.badge.fill",
                                  title: "Уведомления iOS",
                                  value: vm.isNotificationAuthorized ? "Разрешены" : "Не разрешены",
                                  color: vm.isNotificationAuthorized ? .green : .red)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(radius: 2)
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Анализ сна")
                            .font(.headline)
                        
                        HStack {
                            Image(systemName: "bed.double.fill")
                                .foregroundColor(.purple)
                            VStack(alignment: .leading) {
                                Text("Среднее время засыпания")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(vm.averageSleepTime)
                                    .font(.title2).bold()
                            }
                        }
                        
                        HStack {
                            Image(systemName: "alarm.fill")
                                .foregroundColor(.orange)
                            VStack(alignment: .leading) {
                                Text("Напоминание установлено на")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(vm.scheduledReminderTime)
                                    .font(.title2).bold()
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(radius: 2)
                    
                    Text(vm.statusMessage)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    VStack(spacing: 12) {
                        Button(action: { vm.setupAll() }) {
                            Text("Настроить / Обновить данные")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.purple)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                        Button(action: {
                            if vm.averageSleepTime != "—" {
                                let comps = vm.averageSleepTime.split(separator: ":")
                                if comps.count == 2, let h = Int(comps[0]), let m = Int(comps[1]) {
                                    var dateComps = DateComponents()
                                    dateComps.hour = h
                                    dateComps.minute = m
                                    if let d = Calendar.current.date(from: dateComps) {
                                        manualDate = d
                                    }
                                }
                            }
                            showManualInput = true
                        }) {
                            Text("Указать время сна вручную")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(10)
                        }
                        Button(action: { vm.resetData() }) {
                            HStack {
                                Image(systemName: "trash")
                                Text("Сбросить данные и уведомления")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red.opacity(0.1))
                            .foregroundColor(.red)
                            .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Умные уведомления")
            .onAppear {
                vm.checkStatusOnly()
            }
            .sheet(isPresented: $showManualInput) {
                NavigationView {
                    Form {
                        Section(header: Text("Выберите время, когда вы обычно ложитесь спать")) {
                            DatePicker("Время сна", selection: $manualDate, displayedComponents: .hourAndMinute)
                        }
                    }
                    .navigationTitle("Ручной ввод")
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) {
                            Button("Отмена") { showManualInput = false }
                        }
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Сохранить") {
                                let calendar = Calendar.current
                                let hour = calendar.component(.hour, from: manualDate)
                                let minute = calendar.component(.minute, from: manualDate)
                                vm.setManualSleepTime(hour: hour, minute: minute)
                                showManualInput = false
                            }
                            .fontWeight(.bold)
                        }
                    }
                }
            }
        }
    }
    
    private func statusRow(icon: String, title: String, value: String, color: Color) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title3)
            VStack(alignment: .leading) {
                Text(title).font(.subheadline)
                Text(value).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
        }
    }
}
