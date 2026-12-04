//
//  BudgetDashboardView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Pantalla principal de la pestaña Presupuesto: reúne el estado financiero de tus viajes
/// y un conversor de divisas en tiempo real conectado a una API REST (`CurrencyService`).
struct BudgetDashboardView: View {
    @Query(sort: \Trip.startDate, order: .forward) private var trips: [Trip]

    @State private var viewModel = BudgetViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Bloque 1: Conversor de divisas conectado a API real
                    currencyConverterCard

                    // Bloque 2: Presupuestos de todos tus viajes
                    tripsBudgetSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Presupuesto")
            .task {
                await viewModel.loadExchangeRate()
            }
        }
    }

    // MARK: - Conversor de divisas en tiempo real

    private var currencyConverterCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Conversor de divisas", systemImage: "arrow.left.arrow.right.circle.fill")
                    .font(.headline)

                Spacer()

                if viewModel.isLoadingRates {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button {
                        Task { await viewModel.loadExchangeRate(forceRefresh: true) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Actualizar tasas")
                }
            }

            // Campo numérico para ingresar el monto a convertir
            HStack {
                Text("Monto")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                TextField(
                    "100",
                    value: $viewModel.amountToConvert,
                    format: .number.precision(.fractionLength(0...2))
                )
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.title3.bold())
                .frame(maxWidth: 160)
            }
            .padding(12)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Selectores de moneda origen / botón intercambiar / moneda destino
            HStack(spacing: 10) {
                currencyPickerMenu(title: "De", selection: $viewModel.sourceCurrency)
                    .onChange(of: viewModel.sourceCurrency) { _, _ in
                        Task { await viewModel.loadExchangeRate() }
                    }

                Button {
                    Task { await viewModel.swapCurrencies() }
                } label: {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 40, height: 40)
                }
                .adaptiveGlassButtonStyle()
                .accessibilityLabel("Intercambiar monedas")

                currencyPickerMenu(title: "A", selection: $viewModel.targetCurrency)
                    .onChange(of: viewModel.targetCurrency) { _, _ in
                        Task { await viewModel.loadExchangeRate() }
                    }
            }

            // Resultado calculado en vivo
            if let converted = viewModel.convertedAmount, let rate = viewModel.currentRate {
                VStack(alignment: .leading, spacing: 4) {
                    Text(converted.formatted(.currency(code: viewModel.targetCurrency.rawValue).precision(.fractionLength(0...2))))
                        .font(.title2.bold())
                        .foregroundStyle(.blue)

                    Text("1 \(viewModel.sourceCurrency.rawValue) = \(rate.formatted(.number.precision(.fractionLength(2...4)))) \(viewModel.targetCurrency.rawValue)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color.blue.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else if let error = viewModel.rateErrorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func currencyPickerMenu(title: String, selection: Binding<CurrencyCode>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)

            Picker(title, selection: selection) {
                ForEach(CurrencyCode.allCases) { code in
                    Text(code.rawValue).tag(code)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Resumen de presupuestos por viaje

    private var tripsBudgetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Presupuesto por viaje")
                .font(.headline)
                .padding(.horizontal, 4)

            if trips.isEmpty {
                ContentUnavailableView(
                    "Sin viajes todavía",
                    systemImage: "suitcase.rolling.fill",
                    description: Text("Crea un viaje en la pestaña Viajes para llevar control de tus vuelos, hoteles y gastos.")
                )
                .padding(.vertical, 20)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                ForEach(trips) { trip in
                    NavigationLink {
                        TripDetailView(trip: trip)
                    } label: {
                        tripBudgetSummaryRow(trip)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func tripBudgetSummaryRow(_ trip: Trip) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: trip.symbolName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(trip.themeColor.gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(trip.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(trip.destination)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(trip.formattedAmount(trip.totalSpent))
                        .font(.subheadline.bold())
                        .foregroundStyle(trip.remainingBudget < 0 && trip.budgetLimit > 0 ? .red : .primary)

                    if trip.budgetLimit > 0 {
                        Text("de \(trip.formattedAmount(trip.budgetLimit))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Sin límite")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if trip.budgetLimit > 0 {
                ProgressView(value: min(trip.budgetProgress, 1.0))
                    .tint(trip.remainingBudget < 0 ? .red : trip.themeColor.color)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview {
    BudgetDashboardView()
        .modelContainer(for: [Trip.self, Flight.self, Hotel.self, Expense.self], inMemory: true)
}
