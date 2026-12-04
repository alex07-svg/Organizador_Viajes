//
//  ItineraryItem.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Categorías para clasificar cada actividad del itinerario diario.
enum ItineraryCategory: String, Codable, CaseIterable, Identifiable {
    case sightseeing
    case food
    case transport
    case activity
    case shopping
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sightseeing: "Turismo"
        case .food: "Comida"
        case .transport: "Transporte"
        case .activity: "Actividad"
        case .shopping: "Compras"
        case .other: "Otro"
        }
    }

    /// Nombre del ícono oficial de Apple (SF Symbol).
    var symbolName: String {
        switch self {
        case .sightseeing: "camera.fill"
        case .food: "fork.knife"
        case .transport: "tram.fill"
        case .activity: "ticket.fill"
        case .shopping: "bag.fill"
        case .other: "star.fill"
        }
    }
}

/// Modelo que representa una actividad programada dentro del itinerario de un viaje.
@Model
final class ItineraryItem {
    var id: UUID
    var title: String
    var date: Date
    var locationName: String
    var categoryRawValue: String
    var notes: String
    var isCompleted: Bool

    /// Relación inversa hacia el viaje correspondiente.
    var trip: Trip?

    init(
        id: UUID = UUID(),
        title: String,
        date: Date,
        locationName: String = "",
        category: ItineraryCategory = .sightseeing,
        notes: String = "",
        isCompleted: Bool = false,
        trip: Trip? = nil
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.locationName = locationName
        self.categoryRawValue = category.rawValue
        self.notes = notes
        self.isCompleted = isCompleted
        self.trip = trip
    }

    /// Propiedad computada para trabajar con el enum de categoría con seguridad de tipos.
    var category: ItineraryCategory {
        get { ItineraryCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }
}
