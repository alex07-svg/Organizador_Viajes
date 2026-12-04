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
    var id: UUID = UUID()
    var title: String = ""
    var destination: String = ""
    var startDate: Date = Date.now
    var endDate: Date = Date.now
    var budgetLimit: Double = 0
    var currencyRawValue: String = CurrencyCode.usd.rawValue
    var notes: String = ""
    var symbolName: String = "airplane"
    var themeColorRawValue: String = TripThemeColor.blue.rawValue
    var coverImageURL: String?
    var latitude: Double?
    var longitude: Double?
    var createdAt: Date = Date.now

    // Relaciones opcionales requeridas por CloudKit: un viaje puede tener múltiples vuelos,
    // hoteles, actividades, favoritos y gastos.
    // `deleteRule: .cascade` elimina automáticamente los elementos hijos si se borra el viaje.
    @Relationship(deleteRule: .cascade, inverse: \Flight.trip)
    var flights: [Flight]? = []

    @Relationship(deleteRule: .cascade, inverse: \Hotel.trip)
    var hotels: [Hotel]? = []

    @Relationship(deleteRule: .cascade, inverse: \ItineraryItem.trip)
    var itineraryItems: [ItineraryItem]? = []

    // `deleteRule: .nullify` mantiene guardados tus lugares favoritos aunque borres el viaje.
    @Relationship(deleteRule: .nullify, inverse: \FavoritePlace.trip)
    var favoritePlaces: [FavoritePlace]? = []

    @Relationship(deleteRule: .cascade, inverse: \Expense.trip)
    var expenses: [Expense]? = []

    @Relationship(deleteRule: .cascade, inverse: \PackingItem.trip)
    var packingItems: [PackingItem]? = []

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

    // MARK: - Accesores seguros para relaciones opcionales (CloudKit)

    /// Lista segura de vuelos (evita manejar opcionales en la interfaz cuando CloudKit hidrata `nil`).
    var flightsList: [Flight] { flights ?? [] }

    /// Lista segura de hoteles.
    var hotelsList: [Hotel] { hotels ?? [] }

    /// Lista segura de actividades del itinerario.
    var itineraryItemsList: [ItineraryItem] { itineraryItems ?? [] }

    /// Lista segura de lugares favoritos vinculados al viaje.
    var favoritePlacesList: [FavoritePlace] { favoritePlaces ?? [] }

    /// Lista segura de gastos registrados en el viaje.
    var expensesList: [Expense] { expenses ?? [] }

    /// Lista segura de artículos de equipaje del viaje.
    var packingItemsList: [PackingItem] { packingItems ?? [] }

    /// Agrega un vuelo garantizando que el arreglo opcional esté inicializado.
    func addFlight(_ flight: Flight) {
        if flights == nil { flights = [] }
        flights?.append(flight)
    }

    /// Elimina un vuelo por su identificador.
    func removeFlight(_ flight: Flight) {
        flights?.removeAll { $0.id == flight.id }
    }

    /// Agrega un hotel garantizando que el arreglo opcional esté inicializado.
    func addHotel(_ hotel: Hotel) {
        if hotels == nil { hotels = [] }
        hotels?.append(hotel)
    }

    /// Elimina un hotel por su identificador.
    func removeHotel(_ hotel: Hotel) {
        hotels?.removeAll { $0.id == hotel.id }
    }

    /// Agrega una actividad al itinerario garantizando que el arreglo opcional esté inicializado.
    func addItineraryItem(_ item: ItineraryItem) {
        if itineraryItems == nil { itineraryItems = [] }
        itineraryItems?.append(item)
    }

    /// Elimina una actividad del itinerario por su identificador.
    func removeItineraryItem(_ item: ItineraryItem) {
        itineraryItems?.removeAll { $0.id == item.id }
    }

    /// Vincula un lugar favorito al viaje garantizando que el arreglo opcional esté inicializado.
    func addFavoritePlace(_ place: FavoritePlace) {
        if favoritePlaces == nil { favoritePlaces = [] }
        favoritePlaces?.append(place)
    }

    /// Desvincula un lugar favorito por su identificador.
    func removeFavoritePlace(_ place: FavoritePlace) {
        favoritePlaces?.removeAll { $0.id == place.id }
    }

    /// Agrega un gasto garantizando que el arreglo opcional esté inicializado.
    func addExpense(_ expense: Expense) {
        if expenses == nil { expenses = [] }
        expenses?.append(expense)
    }

    /// Elimina un gasto por su identificador.
    func removeExpense(_ expense: Expense) {
        expenses?.removeAll { $0.id == expense.id }
    }

    /// Agrega un artículo de equipaje garantizando que el arreglo opcional esté inicializado.
    func addPackingItem(_ item: PackingItem) {
        if packingItems == nil { packingItems = [] }
        packingItems?.append(item)
    }

    /// Elimina un artículo de equipaje por su identificador.
    func removePackingItem(_ item: PackingItem) {
        packingItems?.removeAll { $0.id == item.id }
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
        flightsList.reduce(0) { $0 + $1.cost }
    }

    /// Costo total de todos los hoteles registrados en el viaje.
    var totalHotelsCost: Double {
        hotelsList.reduce(0) { $0 + $1.cost }
    }

    /// Suma de todos los gastos adicionales (comida, transporte, actividades, etc.).
    var totalExtraExpenses: Double {
        expensesList.reduce(0) { $0 + $1.amount }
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
