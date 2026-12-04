//
//  FavoritePlace.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Categorías para organizar lugares favoritos en el mapa.
enum PlaceCategory: String, Codable, CaseIterable, Identifiable {
    case landmark
    case restaurant
    case cafe
    case museum
    case nature
    case shopping
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .landmark: "Monumento"
        case .restaurant: "Restaurante"
        case .cafe: "Cafetería"
        case .museum: "Museo"
        case .nature: "Naturaleza"
        case .shopping: "Tiendas"
        case .other: "Otro"
        }
    }

    var symbolName: String {
        switch self {
        case .landmark: "mappin.and.ellipse"
        case .restaurant: "fork.knife"
        case .cafe: "cup.and.saucer.fill"
        case .museum: "building.columns.fill"
        case .nature: "leaf.fill"
        case .shopping: "bag.fill"
        case .other: "heart.fill"
        }
    }
}

/// Modelo que representa un lugar favorito con sus coordenadas geográficas para mostrarlo en MapKit.
@Model
final class FavoritePlace {
    var id: UUID = UUID()
    var name: String = ""
    var address: String = ""
    var categoryRawValue: String = PlaceCategory.landmark.rawValue
    var latitude: Double = 0
    var longitude: Double = 0
    var notes: String = ""
    var isVisited: Bool = false
    var createdAt: Date = Date.now

    /// Opcional: un lugar favorito puede estar asociado a un viaje o ser parte de tu lista general de deseos.
    var trip: Trip?

    init(
        id: UUID = UUID(),
        name: String,
        address: String = "",
        category: PlaceCategory = .landmark,
        latitude: Double,
        longitude: Double,
        notes: String = "",
        isVisited: Bool = false,
        createdAt: Date = .now,
        trip: Trip? = nil
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.categoryRawValue = category.rawValue
        self.latitude = latitude
        self.longitude = longitude
        self.notes = notes
        self.isVisited = isVisited
        self.createdAt = createdAt
        self.trip = trip
    }

    var category: PlaceCategory {
        get { PlaceCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }
}
