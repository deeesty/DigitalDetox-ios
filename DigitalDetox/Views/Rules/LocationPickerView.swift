import SwiftUI
import MapKit
import CoreLocation

struct LocationPickerView: View {
    let title: String
    let initialCoordinate: CLLocationCoordinate2D?
    let onSave: (CLLocationCoordinate2D) -> Void
    
    @Environment(\.dismiss) var dismiss
    @State private var region: MKCoordinateRegion
    @State private var selectedCoordinate: CLLocationCoordinate2D
    
    init(title: String, initialCoordinate: CLLocationCoordinate2D?, onSave: @escaping (CLLocationCoordinate2D) -> Void) {
        self.title = title
        self.initialCoordinate = initialCoordinate
        self.onSave = onSave
        
        let start = initialCoordinate ?? CLLocationCoordinate2D(latitude: 55.75, longitude: 37.61)

        _region = State(initialValue: MKCoordinateRegion(
            center: start,
            span: MKCoordinateSpan(latitudeDelta: 10.0, longitudeDelta: 10.0)
        ))
        _selectedCoordinate = State(initialValue: start)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Map(coordinateRegion: $region, showsUserLocation: true)
                    .ignoresSafeArea()
                    .onTapGesture {
                        selectedCoordinate = region.center
                    }
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: 50))
                    .foregroundColor(.red)
                    .shadow(radius: 5)
                    .allowsHitTesting(false)
                
                VStack {
                    Spacer()
                    HStack(spacing: 20) {
                        Button(action: { zoomIn() }) {
                            Image(systemName: "plus.magnifyingglass")
                                .font(.title2)
                                .padding(12)
                                .background(Color.white.opacity(0.9))
                                .clipShape(Circle())
                                .shadow(radius: 3)
                        }
                        
                        Button(action: { zoomOut() }) {
                            Image(systemName: "minus.magnifyingglass")
                                .font(.title2)
                                .padding(12)
                                .background(Color.white.opacity(0.9))
                                .clipShape(Circle())
                                .shadow(radius: 3)
                        }
                    }
                    .padding(.bottom, 80)
                    
                    Text("Перетащите карту или нажмите на нужное место")
                        .font(.caption)
                        .padding(8)
                        .background(Color.black.opacity(0.6))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                        .padding(.bottom, 20)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        onSave(selectedCoordinate)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
                }
            }
            .onChange(of: region.center.latitude) { _ in syncCoordinate() }
            .onChange(of: region.center.longitude) { _ in syncCoordinate() }
        }
    }
    
    private func syncCoordinate() {
        selectedCoordinate = region.center
    }
    
    private func zoomIn() {
        withAnimation {
            region.span.latitudeDelta /= 2.0
            region.span.longitudeDelta /= 2.0
        }
    }
    
    private func zoomOut() {
        withAnimation {
            region.span.latitudeDelta *= 2.0
            region.span.longitudeDelta *= 2.0
        }
    }
}
