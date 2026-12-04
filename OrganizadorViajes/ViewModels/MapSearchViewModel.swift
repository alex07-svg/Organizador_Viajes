//
//  MapSearchViewModel.swift
//  OrganizadorViajes
//

import Foundation
import MapKit
import Observation

/// Modelo liviano para representar un resultado temporal devuelto por Apple Maps (`MKLocalSearch`).
struct SearchPlaceResult: Identifiable, Hashable {
    let id: UUID
    let name: String
    let address: String
    let latitude: Double
    let longitude: Double
    let suggestedCategory: PlaceCategory

    init(
        id: UUID = UUID(),
        name: String,
        address: String,
        latitude: Double,
        longitude: Double,
        suggestedCategory: PlaceCategory
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.latitude = latitude
        self.longitude = longitude
        self.suggestedCategory = suggestedCategory
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// ViewModel encargado de buscar lugares reales usando `MKLocalSearch` de Apple MapKit.
/// `@Observable` permite que las vistas de SwiftUI se actualicen automáticamente cuando cambian estas propiedades.
@Observable
@MainActor
final class MapSearchViewModel {
    var searchQuery: String = ""
    var results: [SearchPlaceResult] = []
    var isSearching: Bool = false
    var errorMessage: String?

    /// Ejecuta una búsqueda asíncrona en Apple Maps usando `async/await`.
    func search(in region: MKCoordinateRegion? = nil) async {
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            clearSearch()
            return
        }

        isSearching = true
        errorMessage = nil

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmedQuery
        if let region {
            request.region = region
        }

        let localSearch = MKLocalSearch(request: request)

        do {
            let response = try await localSearch.start()
            results = response.mapItems.compactMap { mapItem in
                Self.convertToSearchResult(mapItem)
            }

            if results.isEmpty {
                errorMessage = "No encontramos lugares para \"\(trimmedQuery)\"."
            }
        } catch {
            results = []
            errorMessage = "No se pudo completar la búsqueda. Intenta con otro nombre o ciudad."
        }

        isSearching = false
    }

    /// Limpia la búsqueda actual y sus resultados temporales.
    func clearSearch() {
        searchQuery = ""
        results = []
        errorMessage = nil
        isSearching = false
    }

    // MARK: - Conversión de MKMapItem a nuestro modelo interno

    private static func convertToSearchResult(_ item: MKMapItem) -> SearchPlaceResult? {
        let name = item.name?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let validName = name, !validName.isEmpty else { return nil }

        let coordinate: CLLocationCoordinate2D
        let formattedAddress: String

        if #available(iOS 26.0, *) {
            coordinate = item.location.coordinate
            formattedAddress =
                item.addressRepresentations?.fullAddress(includingRegion: true, singleLine: true) ??
                item.address?.shortAddress ??
                item.address?.fullAddress ??
                ""
        } else {
            coordinate = item.placemark.coordinate
            let components = [
                item.placemark.thoroughfare,
                item.placemark.subThoroughfare,
                item.placemark.locality,
                item.placemark.country
            ]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            formattedAddress = components.joined(separator: ", ")
        }

        return SearchPlaceResult(
            name: validName,
            address: formattedAddress,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            suggestedCategory: inferCategory(from: item.pointOfInterestCategory)
        )
    }

    /// Detecta automáticamente una categoría aproximada a partir de los metadatos de Apple Maps.
    private static func inferCategory(from poiCategory: MKPointOfInterestCategory?) -> PlaceCategory {
        guard let poiCategory else { return .landmark }

        switch poiCategory {
        case .restaurant, .bakery, .brewery, .foodMarket, .winery:
            return .restaurant
        case .cafe:
            return .cafe
        case .museum, .library, .theater:
            return .museum
        case .park, .nationalPark, .beach, .campground:
            return .nature
        case .store:
            return .shopping
        case .landmark, .castle, .fortress, .nationalMonument:
            return .landmark
        default:
            return .other
        }
    }
}
