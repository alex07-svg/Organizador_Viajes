//
//  MapRouteViewModel.swift
//  OrganizadorViajes
//

import Foundation
import MapKit
import Observation
import SwiftUI

/// Modos de transporte soportados para calcular rutas reales con `MKDirections`.
enum RouteTransportMode: String, CaseIterable, Identifiable {
    case walking
    case automobile

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .walking: "A pie"
        case .automobile: "Auto"
        }
    }

    var symbolName: String {
        switch self {
        case .walking: "figure.walk"
        case .automobile: "car.fill"
        }
    }

    var mkTransportType: MKDirectionsTransportType {
        switch self {
        case .walking: .walking
        case .automobile: .automobile
        }
    }

    var tintColor: Color {
        switch self {
        case .walking: .teal
        case .automobile: .blue
        }
    }
}

/// Tipo de punto de origen/destino dentro de la app (hotel guardado, lugar favorito o búsqueda).
enum WaypointKind: String, Hashable {
    case hotel = "Hotel"
    case favorite = "Favorito"
}

/// Punto geográfico unificado que permite calcular rutas entre hoteles y lugares favoritos.
struct RouteWaypoint: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let latitude: Double
    let longitude: Double
    let symbolName: String
    let kind: WaypointKind

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Crea un `RouteWaypoint` a partir de un `FavoritePlace`.
    init(favoritePlace: FavoritePlace) {
        self.id = "place-\(favoritePlace.id.uuidString)"
        self.name = favoritePlace.name
        self.subtitle = favoritePlace.address.isEmpty ? favoritePlace.category.displayName : favoritePlace.address
        self.latitude = favoritePlace.latitude
        self.longitude = favoritePlace.longitude
        self.symbolName = favoritePlace.category.symbolName
        self.kind = .favorite
    }

    /// Crea un `RouteWaypoint` a partir de un `Hotel` si este tiene coordenadas registradas.
    init?(hotel: Hotel) {
        guard let lat = hotel.latitude, let lon = hotel.longitude else { return nil }
        self.id = "hotel-\(hotel.id.uuidString)"
        self.name = hotel.name
        self.subtitle = hotel.address.isEmpty ? "Hotel registrado" : hotel.address
        self.latitude = lat
        self.longitude = lon
        self.symbolName = "bed.double.fill"
        self.kind = .hotel
    }
}

/// ViewModel encargado de calcular rutas reales (polilínea, tiempo estimado, distancia y pasos) con `MKDirections`.
@Observable
@MainActor
final class MapRouteViewModel {
    var origin: RouteWaypoint?
    var destination: RouteWaypoint?
    var transportMode: RouteTransportMode = .walking
    var activeRoute: MKRoute?
    var isCalculating: Bool = false
    var errorMessage: String?

    /// Indica si el usuario está en modo ruta (calculando, mostrando ruta o mostrando un error de ruta).
    var hasActiveSession: Bool {
        activeRoute != nil || isCalculating || errorMessage != nil
    }

    /// Calcula la ruta real entre `origin` y `destination` usando `MKDirections` con `async/await`.
    func calculateRoute() async {
        guard let origin, let destination else {
            errorMessage = "Selecciona un punto de origen y un destino."
            return
        }

        guard origin.id != destination.id else {
            activeRoute = nil
            errorMessage = "El origen y el destino deben ser lugares diferentes."
            return
        }

        isCalculating = true
        errorMessage = nil

        let request = MKDirections.Request()
        request.source = makeMapItem(latitude: origin.latitude, longitude: origin.longitude)
        request.destination = makeMapItem(latitude: destination.latitude, longitude: destination.longitude)
        request.transportType = transportMode.mkTransportType

        let directions = MKDirections(request: request)

        do {
            let response = try await directions.calculate()
            if let bestRoute = response.routes.first {
                activeRoute = bestRoute
            } else {
                activeRoute = nil
                errorMessage = "No se encontró una ruta disponible entre estos dos puntos."
            }
        } catch {
            activeRoute = nil
            errorMessage = "No fue posible trazar la ruta en este modo de transporte. Verifica que ambos puntos estén en la misma región."
        }

        isCalculating = false
    }

    /// Crea un `MKMapItem` compatible con iOS 26+ y con iOS 18.
    private func makeMapItem(latitude: Double, longitude: Double) -> MKMapItem {
        if #available(iOS 26.0, *) {
            return MKMapItem(
                location: CLLocation(latitude: latitude, longitude: longitude),
                address: nil
            )
        } else {
            let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
            return MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        }
    }

    /// Invierte origen y destino y recalcula la ruta automáticamente.
    func swapEndpoints() async {
        let previousOrigin = origin
        origin = destination
        destination = previousOrigin
        await calculateRoute()
    }

    /// Limpia la ruta activa del mapa.
    func clearRoute() {
        activeRoute = nil
        origin = nil
        destination = nil
        errorMessage = nil
        isCalculating = false
    }

    // MARK: - Formateo de resultados de MKRoute

    /// Tiempo estimado legible, por ejemplo: "24 min" o "1 h 15 min".
    var formattedTravelTime: String? {
        guard let seconds = activeRoute?.expectedTravelTime else { return nil }
        let totalMinutes = max(Int((seconds / 60).rounded()), 1)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 && minutes > 0 {
            return "\(hours) h \(minutes) min"
        } else if hours > 0 {
            return "\(hours) h"
        } else {
            return "\(minutes) min"
        }
    }

    /// Distancia total formateada automáticamente en metros o kilómetros según el idioma del dispositivo.
    var formattedDistance: String? {
        guard let meters = activeRoute?.distance else { return nil }
        let measurement = Measurement(value: meters, unit: UnitLength.meters)
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .naturalScale
        formatter.numberFormatter.maximumFractionDigits = 1
        return formatter.string(from: measurement)
    }

    /// Pasos con instrucciones reales (filtra pasos internos vacíos que a veces devuelve MapKit).
    var meaningfulSteps: [MKRoute.Step] {
        guard let steps = activeRoute?.steps else { return [] }
        return steps.filter { !$0.instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// Calcula el rectángulo de cámara con margen extra para encuadrar toda la polilínea cómodamente en pantalla.
    var boundingCameraRect: MKMapRect? {
        guard let rect = activeRoute?.polyline.boundingMapRect else { return nil }
        let paddingX = max(rect.size.width * 0.35, 600)
        let paddingY = max(rect.size.height * 0.45, 600)
        return rect.insetBy(dx: -paddingX, dy: -paddingY)
    }
}
