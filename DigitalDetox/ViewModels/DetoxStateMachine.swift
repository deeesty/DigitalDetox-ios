import Foundation
import CoreML
import SwiftUI
import Combine

class DetoxStateMachine: ObservableObject {
    @Published var currentMode: DetoxMode = .rest
    @Published var decisionSource: DecisionSource = .rule
    @Published var lastInputData: String = ""

    @Published var isMLDisabled: Bool = false
    @Published var isManuallySelected: Bool = false
    
    private var mlPredictor: HabitPredictor?
    
    init() {
        loadMLModel()
        evaluateRealTimeMode()
    }
    
    private func loadMLModel() {
        do {
            let config = MLModelConfiguration()
            self.mlPredictor = try HabitPredictor(configuration: config)
        } catch {
            print("Core ML модель не загружена: \(error)")
            self.mlPredictor = nil
        }
    }

    func setModeManually(_ mode: DetoxMode) {
        currentMode = mode
        decisionSource = .manual
        isManuallySelected = true
        lastInputData = "Режим выбран пользователем вручную"
    }
    
    func toggleML(_ disabled: Bool) {
        isMLDisabled = disabled
        if disabled {
            isManuallySelected = true
        }
    }

    func evaluateRealTimeMode(location: String = "Дом",
                              activityLevel: String = "Низкая",
                              hasCalendarEvent: Bool = false,
                              speed: Double = 0.0) {
        
        guard !isMLDisabled && !isManuallySelected else {
            print("ML/правила отключены")
            return
        }
        
        var finalActivityLevel = activityLevel

        if speed > 1.5 {
            finalActivityLevel = "В движении"
        }
        
        let currentHour = Calendar.current.component(.hour, from: Date())
        
        evaluateMode(
            location: location,
            hour: currentHour,
            activityLevel: finalActivityLevel,
            hasCalendarEvent: hasCalendarEvent
        )
    }
    
    func evaluateMode(location: String, hour: Int, activityLevel: String, hasCalendarEvent: Bool) {
        lastInputData = """
        Время: \(hour):00
        Локация: \(location)
        Активность: \(activityLevel)
        Событие календаря: \(hasCalendarEvent ? "Да" : "Нет")
        """
        
        if hour >= 20 && hour <= 23 && location == "Дом" && activityLevel == "Низкая" {
            currentMode = .rest; decisionSource = .rule; return
        }

        if hour >= 23 || hour <= 7 {
            currentMode = .sleep; decisionSource = .rule; return
        }

        if hasCalendarEvent || (location == "Работа" && hour >= 9 && hour <= 18) {
            currentMode = .work; decisionSource = .rule; return
        }

        if location == "Транспорт" || activityLevel == "В движении" {
            currentMode = .transport; decisionSource = .rule; return
        }
        
        if let predicted = predictWithML(hour: hour, location: location, activity: activityLevel) {
            currentMode = predicted
            decisionSource = .ml
        } else {
            currentMode = .rest
            decisionSource = .rule
        }
    }
    
    private func predictWithML(hour: Int, location: String, activity: String) -> DetoxMode? {
        guard let model = mlPredictor else { return nil }
        
        let locationCode: Int64 = location == "Дом" ? 0 : (location == "Работа" ? 1 : 2)
        let activityCode: Int64 = activity == "Низкая" ? 0 : (activity == "Ходьба" ? 1 : 2)
        
        do {
            let input = HabitPredictorInput(hour: Int64(hour), locationCode: locationCode, activityCode: activityCode)
            let output = try model.prediction(input: input)
            
            switch output.predictedMode {
            case "Work": return .work
            case "Rest": return .rest
            case "Sleep": return .sleep
            case "Transport": return .transport
            default: return nil
            }
        } catch {
            return nil
        }
    }
}
