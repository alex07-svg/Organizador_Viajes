//
//  Trip.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Monedas soportadas para calcular presupuestos de viaje.
enum CurrencyCode: String, Codable, CaseIterable, Identifiable {
    case usd = "USD"
    case eur = "EUR"
    case clp = "CLP"
    case mxn = "MXN"
    case ars = "ARS"
    case cop = "COP"
    case gbp = "GBP"
    case jpy = "JPY"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .usd: "Dólar estadounidense (USD)"
        case .eur: "Euro (EUR)"
        case .clp: "Peso chileno (CLP)"
        case .mxn: "Peso mexicano (MXN)"
        case .ars: "Peso argentino (ARS)"
        case .cop: "Peso colombiano (COP)"
        case .gbp: "Libra esterlina (GBP)"
        case .jpy: "Yen japonés (JPY)"
        }
    }
}

/// Colores temáticos disponibles para personalizar la tarjeta de cada viaje.
enum TripThemeColor: String, Codable, CaseIterable, Identifiable {
    case blue
    case indigo
    case teal
    case orange
    case pink
    case green

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .blue: "Azul"
        case .indigo: "Índigo"
        case .teal: "Turquesa"
        case .orange: "Naranja"
        case .pink: "Rosa"
        case .green: "Verde"
        }
    }
}

/// Modelo principal que representa un viaje completo.
/// La macro `@Model` le indica a SwiftData que guarde esta clase en la base de datos local.
@Model
final class Trip {
    var id: UUID
    var title: String
    var destination: String
    var startDate: Date
    var endDate: Date
    var budgetLimit: Double
    var currencyRawValue: String
    var notes: String
    var symbolName: String
    var themeColorRawValue: String
    var coverImageURL: String?
    var latitude: Double?
    var longitude: Double?
    var createdAt: Date

    // Relaciones: un viaje puede tener múltiples vuelos, hoteles, actividades, favoritos y gastos.
    // `deleteRule: .cascade` elimina automáticamente los elementos hijos si se borra el viaje.
    @Relationship(deleteRule: .cascade, inverse: \Flight.trip)
    var flights: [Flight] = []

    @Relationship(deleteRule: .cascade, inverse: \Hotel.trip)
    var hotels: [Hotel] = []

    @Relationship(deleteRule: .cascade, inverse: \ItineraryItem.trip)
    var itineraryItems: [ItineraryItem] = []

    // `deleteRule: .nullify` mantiene guardados tus lugares favoritos aunque borres el viaje.
    @Relationship(deleteRule: .nullify, inverse: \FavoritePlace.trip)
    var favoritePlaces: [FavoritePlace] = []

    @Relationship(deleteRule: .cascade, inverse: \Expense.trip)
    var expenses: [Expense] = []

    init(
        id: UUID = UUID(),
        title: String,
        destination: String,
        startDate: Date,
        endDate: Date,
        budgetLimit: Double = 0,
        currency: CurrencyCode = .usd,
        notes: String = "",
        symbolName: String = "airplane",
        themeColor: TripThemeColor = .blue,
        coverImageURL: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.destination = destination
        self.startDate = startDate
        self.endDate = endDate
        self.budgetLimit = budgetLimit
        self.currencyRawValue = currency.rawValue
        self.notes = notes
        self.symbolName = symbolName
        self.themeColorRawValue = themeColor.rawValue
        self.coverImageURL = coverImageURL
        self.latitude = latitude
        self.longitude = longitude
        self.createdAt = createdAt
    }

    // MARK: - Propiedades computadas (cálculos derivados, no se guardan en disco)

    /// Convierte el texto guardado en el enum tipado `CurrencyCode`.
    var currency: CurrencyCode {
        get { CurrencyCode(rawValue: currencyRawValue) ?? .usd }
        set { currencyRawValue = newValue.rawValue }
    }

    /// Convierte el texto guardado en el enum tipado `TripThemeColor`.
    var themeColor: TripThemeColor {
        get { TripThemeColor(rawValue: themeColorRawValue) ?? .blue }
        set { themeColorRawValue = newValue.rawValue }
    }

    /// Duración total del viaje en días (mínimo 1 día).
    var durationInDays: Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: endDate)
        let days = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(days + 1, 1)
    }

    /// Costo total de todos los vuelos registrados en el viaje.
    var totalFlightsCost: Double {
        flights.reduce(0) { $0 + $1.cost }
    }

    /// Costo total de todos los hoteles registrados en el viaje.
    var totalHotelsCost: Double {
        hotels.reduce(0) { $0 + $1.cost }
    }

    /// Suma de todos los gastos adicionales (comida, transporte, actividades, etc.).
    var totalExtraExpenses: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    /// Gasto total acumulado del viaje (vuelos + hoteles + gastos adicionales).
    var totalSpent: Double {
        totalFlightsCost + totalHotelsCost + totalExtraExpenses
    }

    /// Presupuesto restante (puede ser negativo si excedes el límite).
    var remainingBudget: Double {
        budgetLimit - totalSpent
    }

    /// Porcentaje del presupuesto utilizado (de 0.0 en adelante).
    var budgetProgress: Double {
        guard budgetLimit > 0 else { return 0 }
        return totalSpent / budgetLimit
    }
}
