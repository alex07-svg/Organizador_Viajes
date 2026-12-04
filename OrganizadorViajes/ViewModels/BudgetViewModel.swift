//
//  BudgetViewModel.swift
//  OrganizadorViajes
//

import Observation
import SwiftUI

/// Elemento de desglose usado por Swift Charts para dibujar la distribución de gastos del viaje.
struct BudgetBreakdownItem: Identifiable {
    let id: String
    let label: String
    let symbolName: String
    let amount: Double
    let color: Color
}

/// Extensión visual para asignar un color característico a cada categoría de gasto.
extension ExpenseCategory {
    var tintColor: Color {
        switch self {
        case .food: .orange
        case .transport: .indigo
        case .activities: .purple
        case .shopping: .pink
        case .health: .red
        case .other: .teal
        }
    }
}

/// ViewModel encargado de los cálculos de presupuesto y la conversión de divisas en tiempo real.
@Observable
@MainActor
final class BudgetViewModel {
    // Estado del conversor de divisas
    var sourceCurrency: CurrencyCode = .usd
    var targetCurrency: CurrencyCode = .clp
    var amountToConvert: Double = 100
    var currentRate: Double?
    var lastUpdatedText: String?
    var isLoadingRates: Bool = false
    var rateErrorMessage: String?

    private let currencyService: CurrencyService
    private var cachedSnapshots: [CurrencyCode: ExchangeRatesSnapshot] = [:]

    init(currencyService: CurrencyService = CurrencyService()) {
        self.currencyService = currencyService
    }

    /// Monto convertido calculado automáticamente a partir de la tasa vigente.
    var convertedAmount: Double? {
        guard let currentRate else { return nil }
        return max(amountToConvert, 0) * currentRate
    }

    /// Intercambia la moneda origen y destino y actualiza la tasa.
    func swapCurrencies() async {
        let previousSource = sourceCurrency
        sourceCurrency = targetCurrency
        targetCurrency = previousSource
        await loadExchangeRate()
    }

    /// Consulta la tasa de cambio usando caché en memoria para evitar peticiones repetidas innecesarias.
    func loadExchangeRate(forceRefresh: Bool = false) async {
        if sourceCurrency == targetCurrency {
            currentRate = 1.0
            rateErrorMessage = nil
            lastUpdatedText = "Misma divisa"
            return
        }

        if !forceRefresh, let cached = cachedSnapshots[sourceCurrency], let rate = cached.rate(to: targetCurrency) {
            currentRate = rate
            lastUpdatedText = cached.lastUpdatedText
            rateErrorMessage = nil
            return
        }

        isLoadingRates = true
        rateErrorMessage = nil

        do {
            let snapshot = try await currencyService.fetchRates(base: sourceCurrency)
            cachedSnapshots[sourceCurrency] = snapshot

            if let rate = snapshot.rate(to: targetCurrency) {
                currentRate = rate
                lastUpdatedText = snapshot.lastUpdatedText
            } else {
                currentRate = nil
                rateErrorMessage = CurrencyServiceError.currencyNotAvailable.localizedDescription
            }
        } catch {
            currentRate = nil
            rateErrorMessage = error.localizedDescription
        }

        isLoadingRates = false
    }

    // MARK: - Cálculos de presupuesto por viaje

    /// Genera el desglose completo del gasto de un viaje (vuelos + hoteles + gastos por categoría).
    static func breakdown(for trip: Trip) -> [BudgetBreakdownItem] {
        var items: [BudgetBreakdownItem] = []

        if trip.totalFlightsCost > 0 {
            items.append(
                BudgetBreakdownItem(
                    id: "flights",
                    label: "Vuelos",
                    symbolName: "airplane",
                    amount: trip.totalFlightsCost,
                    color: .blue
                )
            )
        }

        if trip.totalHotelsCost > 0 {
            items.append(
                BudgetBreakdownItem(
                    id: "hotels",
                    label: "Hoteles",
                    symbolName: "bed.double.fill",
                    amount: trip.totalHotelsCost,
                    color: .cyan
                )
            )
        }

        for category in ExpenseCategory.allCases {
            let sum = trip.expensesList
                .filter { $0.category == category }
                .reduce(0) { $0 + $1.amount }

            if sum > 0 {
                items.append(
                    BudgetBreakdownItem(
                        id: category.rawValue,
                        label: category.displayName,
                        symbolName: category.symbolName,
                        amount: sum,
                        color: category.tintColor
                    )
                )
            }
        }

        return items.sorted { $0.amount > $1.amount }
    }

    /// Calcula el gasto promedio diario del viaje.
    static func averageDailySpend(for trip: Trip) -> Double {
        trip.totalSpent / Double(max(trip.durationInDays, 1))
    }
}
