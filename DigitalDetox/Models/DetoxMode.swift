import Foundation

enum DetoxMode: String, CaseIterable, Identifiable {
    case work = "work"
    case rest = "rest"
    case sleep = "sleep"
    case transport = "transport"
    
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .work: return "Работаю"
        case .rest: return "Отдыхаю"
        case .sleep: return "Сплю"
        case .transport: return "Еду (Транспорт)"
        }
    }
    
    var icon: String {
        switch self {
        case .work: return "briefcase.fill"
        case .rest: return "sofa.fill"
        case .sleep: return "bed.double.fill"
        case .transport: return "car.fill"
        }
    }
}

enum DecisionSource: String {
    case rule = "Правило"
    case ml = "Core ML"
    case manual = "Вручную"
}
