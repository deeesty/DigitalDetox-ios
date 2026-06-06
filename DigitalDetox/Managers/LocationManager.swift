import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    @Published var currentZone: String = "Неизвестно"
    @Published var isAuthorized: Bool = false
    
    @Published var currentSpeed: Double = 0.0
    
    @Published var isGeolocationEnabled: Bool = true {
        didSet {
            if isGeolocationEnabled { startUpdating() } else { stopUpdating() }
        }
    }
    
    @Published var homeCoordinate: CLLocationCoordinate2D?
    @Published var workCoordinate: CLLocationCoordinate2D?
    
    private let zoneRadius: CLLocationDistance = 200
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        
        loadSavedLocations()
        
        let defaults = UserDefaults.standard
        if defaults.contains(key: "isGeolocationEnabled") {
            self.isGeolocationEnabled = defaults.bool(forKey: "isGeolocationEnabled")
        }
    }
    
    
    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }
    
    func startUpdating() {
        if isGeolocationEnabled && isAuthorized {
            manager.startUpdatingLocation()
        }
    }
    
    func stopUpdating() {
        manager.stopUpdatingLocation()
        currentZone = "Геолокация отключена"
    }
    
    func toggleGeolocation(_ isEnabled: Bool) {
        isGeolocationEnabled = isEnabled
        UserDefaults.standard.set(isEnabled, forKey: "isGeolocationEnabled")
    }
    
    func saveLocation(type: LocationType, coordinate: CLLocationCoordinate2D) {
        if type == .home {
            homeCoordinate = coordinate
        } else {
            workCoordinate = coordinate
        }
        
        let defaults = UserDefaults.standard
        defaults.set(coordinate.latitude, forKey: "\(type.rawValue)Lat")
        defaults.set(coordinate.longitude, forKey: "\(type.rawValue)Lon")
        
        updateZoneBasedOnCurrentLocation()
    }
    
    private func loadSavedLocations() {
        let defaults = UserDefaults.standard
        if let lat = defaults.object(forKey: "homeLat") as? Double,
           let lon = defaults.object(forKey: "homeLon") as? Double {
            homeCoordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
        if let lat = defaults.object(forKey: "workLat") as? Double,
           let lon = defaults.object(forKey: "workLon") as? Double {
            workCoordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
    }
    
    enum LocationType: String {
        case home = "home"
        case work = "work"
    }
    
    private func updateZoneBasedOnCurrentLocation() {
        guard let location = manager.location else { return }
        
        var closestZone: String = "Другое"
        var minDistance: CLLocationDistance = Double.greatestFiniteMagnitude
        
        if let home = homeCoordinate {
            let homeLoc = CLLocation(latitude: home.latitude, longitude: home.longitude)
            let dist = location.distance(from: homeLoc)
            if dist < zoneRadius && dist < minDistance {
                closestZone = "Дом"
                minDistance = dist
            }
        }
        
        if let work = workCoordinate {
            let workLoc = CLLocation(latitude: work.latitude, longitude: work.longitude)
            let dist = location.distance(from: workLoc)
            if dist < zoneRadius && dist < minDistance {
                closestZone = "Работа"
                minDistance = dist
            }
        }
        
        currentZone = closestZone
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if isGeolocationEnabled, let location = locations.last {
            updateZoneBasedOnCurrentLocation()
            self.currentSpeed = location.speed >= 0 ? location.speed : 0.0
        }
        isAuthorized = true
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            isAuthorized = true
            if isGeolocationEnabled {
                startUpdating()
            }
        case .denied, .restricted:
            isAuthorized = false
            currentZone = "Доступ запрещен"
        default:
            break
        }
    }
}

extension UserDefaults {
    func contains(key: String) -> Bool {
        return object(forKey: key) != nil
    }
}
