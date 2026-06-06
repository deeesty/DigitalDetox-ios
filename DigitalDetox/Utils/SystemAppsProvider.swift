import Foundation
import SwiftUI

struct SystemApp: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let icon: String
    let bundleId: String
    let category: AppCategory
    
    enum AppCategory: String {
        case social = "Соцсети"
        case messenger = "Мессенджеры"
        case browser = "Браузеры"
        case entertainment = "Развлечения"
        case system = "Системные"
        case productivity = "Продуктивность"
    }
}

class SystemAppsProvider {
    static let shared = SystemAppsProvider()
    
    let availableApps: [SystemApp]
    let defaultAllowedApps: [SystemApp]
    let defaultBlockedApps: [SystemApp]
    
    private init() {
        let apps: [SystemApp] = [
            SystemApp(name: "Safari", icon: "safari.fill", bundleId: "com.apple.mobilesafari", category: .browser),
            SystemApp(name: "Сообщения", icon: "message.fill", bundleId: "com.apple.MobileSMS", category: .messenger),
            SystemApp(name: "Почта", icon: "envelope.fill", bundleId: "com.apple.mobilemail", category: .productivity),
            SystemApp(name: "Телефон", icon: "phone.fill", bundleId: "com.apple.mobilephone", category: .system),
            
            SystemApp(name: "YouTube", icon: "play.rectangle.fill", bundleId: "com.google.ios.youtube", category: .entertainment),
            SystemApp(name: "TikTok", icon: "music.note", bundleId: "com.zhiliaoapp.musically", category: .entertainment),
            SystemApp(name: "Instagram", icon: "camera.fill", bundleId: "com.burbn.instagram", category: .social),
            SystemApp(name: "VK", icon: "v.circle.fill", bundleId: "com.vk.vkclient", category: .social),
            SystemApp(name: "Telegram", icon: "paperplane.fill", bundleId: "ru.keepcoder.Telegram", category: .messenger),
            SystemApp(name: "WhatsApp", icon: "phone.bubble.left.fill", bundleId: "net.whatsapp.WhatsApp", category: .messenger),
            
            SystemApp(name: "Карты", icon: "map.fill", bundleId: "com.apple.Maps", category: .system),
            SystemApp(name: "Фото", icon: "photo.fill", bundleId: "com.apple.mobileslideshow", category: .system),
            SystemApp(name: "Камера", icon: "camera.fill", bundleId: "com.apple.camera", category: .system),
            SystemApp(name: "Часы", icon: "clock.fill", bundleId: "com.apple.mobiletimer", category: .system),
            SystemApp(name: "Калькулятор", icon: "plus.forwardslash.minus", bundleId: "com.apple.calculator", category: .system),
            SystemApp(name: "Здоровье", icon: "heart.fill", bundleId: "com.apple.Health", category: .system),
            SystemApp(name: "Настройки", icon: "gearshape.fill", bundleId: "com.apple.Preferences", category: .system),
            
            SystemApp(name: "Заметки", icon: "note.text", bundleId: "com.apple.mobilenotes", category: .productivity),
            SystemApp(name: "Файлы", icon: "folder.fill", bundleId: "com.apple.Files", category: .productivity),
            SystemApp(name: "App Store", icon: "bag.fill", bundleId: "com.apple.AppStore", category: .system),
            
            SystemApp(name: "Музыка", icon: "music.note", bundleId: "com.apple.Music", category: .entertainment),
            SystemApp(name: "Подкасты", icon: "mic.fill", bundleId: "com.apple.podcasts", category: .entertainment)
        ]
        
        self.availableApps = apps
        
        self.defaultAllowedApps = [
            "Телефон", "Сообщения", "Карты", "Почта"
        ].compactMap { name in apps.first { $0.name == name } }
        
        self.defaultBlockedApps = [
            "VK", "Instagram", "TikTok", "YouTube"
        ].compactMap { name in apps.first { $0.name == name } }
    }
    
    func getApp(byName name: String) -> SystemApp? {
        return availableApps.first { $0.name == name }
    }
}
