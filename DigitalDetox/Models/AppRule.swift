import Foundation

struct AppRule: Identifiable, Codable {
    let id: UUID
    var context: String
    var startTime: String
    var endTime: String
    var blockedApps: [String]
    var allowedContacts: [String]
    var isAlways: Bool
    
    init(id: UUID = UUID(),
         context: String = "Дом",
         startTime: String = "20:00",
         endTime: String = "23:00",
         blockedApps: [String] = [],
         allowedContacts: [String] = [],
         isAlways: Bool = false) {
        self.id = id
        self.context = context
        self.startTime = startTime
        self.endTime = endTime
        self.blockedApps = blockedApps
        self.allowedContacts = allowedContacts
        self.isAlways = isAlways
    }
}
