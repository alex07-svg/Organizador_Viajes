//
//  Expense.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Categorías para clasificar los gastos del presupuesto de viaje.
enum ExpenseCategory: String, Codable, CaseIterable, Identifiable {
    case food
    case transport
    case activities
    case shopping
    case health
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .food: "Comida"
        case .transport: "Transporte"
        case .activities: "Actividades"
        case .shopping: "Compras"
        case .health: "Salud y seguro"
        case .other: "Otros"
        }
    }

    var symbolName: String {
        switch self {
        case .food: "fork.knife"
        case .transport: "car.fill"
        case .activities: "ticket.fill"
        case .shopping: "bag.fill"
        case .health: "cross.case.fill"
        case .other: "creditcard.fill"
        }
    }
}

/// Modelo que representa un gasto individual asociado a un viaje.
@Model
final class Expense {
    var id: UUID = UUID()
    var title: String = ""
    var amount: Double = 0
    var date: Date = Date.now
    var categoryRawValue: String = ExpenseCategory.food.rawValue
    var notes: String = ""

    /// Relación inversa hacia el viaje donde se realizó este gasto.
    var trip: Trip?

    init(
        id: UUID = UUID(),
        title: String,
        amount: Double,
        date: Date = .now,
        category: ExpenseCategory = .food,
        notes: String = "",
        trip: Trip? = nil
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.date = date
        self.categoryRawValue = category.rawValue
        self.notes = notes
        self.trip = trip
    }

    var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }
}
