//
//  PackingItem.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Categorías para organizar la lista de equipaje / maleta de cada viaje.
enum PackingCategory: String, Codable, CaseIterable, Identifiable {
    case documents
    case clothing
    case electronics
    case toiletries
    case accessories
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .documents: "Documentos"
        case .clothing: "Ropa y calzado"
        case .electronics: "Tecnología"
        case .toiletries: "Aseo y salud"
        case .accessories: "Accesorios"
        case .other: "Otros"
        }
    }

    /// Nombre del ícono oficial SF Symbol para cada categoría.
    var symbolName: String {
        switch self {
        case .documents: "doc.text.fill"
        case .clothing: "tshirt.fill"
        case .electronics: "cable.connector"
        case .toiletries: "cross.case.fill"
        case .accessories: "eyeglasses"
        case .other: "suitcase.fill"
        }
    }
}

/// Modelo SwiftData (compatible con CloudKit) que representa un artículo dentro de la maleta de un viaje.
@Model
final class PackingItem {
    var id: UUID = UUID()
    var name: String = ""
    var quantity: Int = 1
    var categoryRawValue: String = PackingCategory.clothing.rawValue
    var isPacked: Bool = false
    var notes: String = ""
    var createdAt: Date = Date.now

    /// Relación inversa opcional hacia el viaje dueño de este artículo.
    var trip: Trip?

    init(
        id: UUID = UUID(),
        name: String,
        quantity: Int = 1,
        category: PackingCategory = .clothing,
        isPacked: Bool = false,
        notes: String = "",
        createdAt: Date = .now,
        trip: Trip? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = max(quantity, 1)
        self.categoryRawValue = category.rawValue
        self.isPacked = isPacked
        self.notes = notes
        self.createdAt = createdAt
        self.trip = trip
    }

    /// Propiedad computada para trabajar con el enum de categoría de forma segura.
    var category: PackingCategory {
        get { PackingCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }
}

/// Plantillas rápidas de equipaje para que el usuario arme su maleta en segundos.
enum PackingPreset: String, CaseIterable, Identifiable {
    case essentials
    case beach
    case coldWeather

    var id: String { rawValue }

    var title: String {
        switch self {
        case .essentials: "Esenciales"
        case .beach: "Playa y sol"
        case .coldWeather: "Clima frío"
        }
    }

    var symbolName: String {
        switch self {
        case .essentials: "checklist"
        case .beach: "sun.max.fill"
        case .coldWeather: "snowflake"
        }
    }

    var suggestedItems: [(name: String, quantity: Int, category: PackingCategory)] {
        switch self {
        case .essentials:
            return [
                ("Pasaporte / Documento de identidad", 1, .documents),
                ("Tarjetas y efectivo", 1, .documents),
                ("Seguro de viaje", 1, .documents),
                ("Cargador de teléfono", 1, .electronics),
                ("Batería portátil (Power Bank)", 1, .electronics),
                ("Adaptador de corriente", 1, .electronics),
                ("Cepillo y pasta dental", 1, .toiletries),
                ("Medicamentos básicos", 1, .toiletries),
                ("Ropa interior", 5, .clothing),
                ("Calzado cómodo para caminar", 1, .clothing)
            ]
        case .beach:
            return [
                ("Traje de baño", 2, .clothing),
                ("Sandalias", 1, .clothing),
                ("Protector solar", 1, .toiletries),
                ("Lentes de sol", 1, .accessories),
                ("Sombrero o gorra", 1, .accessories),
                ("Toalla de microfibra", 1, .other)
            ]
        case .coldWeather:
            return [
                ("Chaqueta térmica / abrigo", 1, .clothing),
                ("Primera capa térmica", 2, .clothing),
                ("Guantes y gorro", 1, .accessories),
                ("Bufanda", 1, .accessories),
                ("Calcetines gruesos", 4, .clothing),
                ("Bálsamo labial y crema hidratante", 1, .toiletries)
            ]
        }
    }
}
