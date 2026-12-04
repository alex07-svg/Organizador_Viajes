//
//  TripBudgetView.swift
//  OrganizadorViajes
//

import Charts
import SwiftData
import SwiftUI

/// Sección de Presupuesto dentro del detalle de un viaje: resumen, gráfico por categoría y gastos adicionales.
struct TripBudgetView: View {
    @Environment(\.modelContext) private var modelContext

    let trip: Trip

    @State private var isShowingNewExpenseSheet = false
    @State private var expenseToEdit: Expense?

    private var breakdownItems: [BudgetBreakdownItem] {
        BudgetViewModel.breakdown(for: trip)
    }

    private var sortedExpenses: [Expense] {
        trip.expenses.sorted { $0.date > $1.date }
    }

    private var dailyAverage: Double {
        BudgetViewModel.averageDailySpend(for: trip)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Tarjeta principal con total gastado, límite, disponible y promedio diario
            overviewCard

            // Gráfico nativo de dona (Swift Charts) si ya existe al menos un costo
            if !breakdownItems.isEmpty {
                breakdownChartCard
            }

            // Lista de gastos adicionales con botón de registro rápido
            expensesListSection
        }
        .sheet(isPresented: $isShowingNewExpenseSheet) {
            ExpenseFormView(trip: trip)
        }
        .sheet(item: $expenseToEdit) { expense in
            ExpenseFormView(trip: trip, expenseToEdit: expense)
        }
    }

    // MARK: - Resumen financiero del viaje

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Gasto total acumulado")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(trip.formattedAmount(trip.totalSpent))
                        .font(.title.bold())
                        .foregroundStyle(trip.remainingBudget < 0 && trip.budgetLimit > 0 ? .red : .primary)
                }

                Spacer()

                Button {
                    isShowingNewExpenseSheet = true
                } label: {
                    Label("Gasto", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.glassProminent)
                .tint(trip.themeColor.color)
            }

            if trip.budgetLimit > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: min(trip.budgetProgress, 1.0))
                        .tint(trip.remainingBudget < 0 ? .red : trip.themeColor.color)

                    HStack {
                        Text("Presupuesto: \(trip.formattedAmount(trip.budgetLimit))")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(
                            trip.remainingBudget >= 0
                            ? "Disponible: \(trip.formattedAmount(trip.remainingBudget))"
                            : "Excedido: \(trip.formattedAmount(abs(trip.remainingBudget)))"
                        )
                        .fontWeight(.semibold)
                        .foregroundStyle(trip.remainingBudget < 0 ? .red : .green)
                    }
                    .font(.caption)
                }
            }

            Divider()

            HStack {
                miniStat(title: "Promedio / día", value: trip.formattedAmount(dailyAverage))
                Spacer()
                miniStat(title: "Reservas", value: trip.formattedAmount(trip.totalFlightsCost + trip.totalHotelsCost))
                Spacer()
                miniStat(title: "Otros gastos", value: trip.formattedAmount(trip.totalExtraExpenses))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func miniStat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold))
        }
    }

    // MARK: - Gráfico de distribución con Swift Charts

    private var breakdownChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Distribución del presupuesto", systemImage: "chart.pie.fill")
                .font(.headline)

            Chart(breakdownItems) { item in
                SectorMark(
                    angle: .value("Monto", item.amount),
                    innerRadius: .ratio(0.62),
                    angularInset: 2
                )
                .cornerRadius(6)
                .foregroundStyle(item.color.gradient)
            }
            .frame(height: 190)
            .chartBackground { _ in
                VStack(spacing: 2) {
                    Text("Total")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(trip.formattedAmount(trip.totalSpent))
                        .font(.subheadline.bold())
                }
            }

            // Leyenda detallada con porcentajes
            VStack(spacing: 10) {
                ForEach(breakdownItems) { item in
                    let percentage = trip.totalSpent > 0 ? (item.amount / trip.totalSpent) : 0
                    HStack(spacing: 10) {
                        Image(systemName: item.symbolName)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(item.color.gradient, in: Circle())

                        Text(item.label)
                            .font(.subheadline)

                        Spacer()

                        Text(percentage.formatted(.percent.precision(.fractionLength(0))))
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(trip.formattedAmount(item.amount))
                            .font(.subheadline.weight(.semibold))
                            .frame(minWidth: 74, alignment: .trailing)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Lista de gastos adicionales

    private var expensesListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Gastos registrados", systemImage: "list.bullet.rectangle.portrait")
                    .font(.headline)
                Spacer()
                Text("\(sortedExpenses.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(.tertiarySystemFill), in: Capsule())
            }

            if sortedExpenses.isEmpty {
                VStack(spacing: 10) {
                    Text("Aún no registras gastos adicionales (comida, transporte, entradas o compras).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    Button("Registrar primer gasto") {
                        isShowingNewExpenseSheet = true
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(trip.themeColor.color)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .padding(.horizontal, 16)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                ForEach(sortedExpenses) { expense in
                    expenseRow(expense)
                        .onTapGesture {
                            expenseToEdit = expense
                        }
                        .contextMenu {
                            Button {
                                expenseToEdit = expense
                            } label: {
                                Label("Editar gasto", systemImage: "pencil")
                            }

                            Button(role: .destructive) {
                                deleteExpense(expense)
                            } label: {
                                Label("Eliminar gasto", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }

    private func expenseRow(_ expense: Expense) -> some View {
        HStack(spacing: 12) {
            Image(systemName: expense.category.symbolName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(expense.category.tintColor)
                .frame(width: 38, height: 38)
                .background(expense.category.tintColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(expense.category.displayName)
                    Text("·")
                    Text(expense.date.formatted(.dateTime.day().month(.abbreviated)))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Text(trip.formattedAmount(expense.amount))
                .font(.subheadline.weight(.semibold))
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func deleteExpense(_ expense: Expense) {
        withAnimation {
            trip.expenses.removeAll { $0.id == expense.id }
            modelContext.delete(expense)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Trip.self, Flight.self, Hotel.self, Expense.self, configurations: config)

    let trip = Trip(
        title: "Verano en Madrid",
        destination: "Madrid, España",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 6, to: .now) ?? .now,
        budgetLimit: 2000,
        currency: .eur,
        themeColor: .indigo
    )
    container.mainContext.insert(trip)

    let flight = Flight(
        airline: "Iberia",
        flightNumber: "IB6830",
        departureAirport: "SCL",
        arrivalAirport: "MAD",
        departureDate: .now,
        arrivalDate: .now,
        cost: 780,
        trip: trip
    )
    let dinner = Expense(title: "Cena en La Latina", amount: 65, category: .food, trip: trip)
    let museum = Expense(title: "Entradas Museo del Prado", amount: 30, category: .activities, trip: trip)

    container.mainContext.insert(flight)
    container.mainContext.insert(dinner)
    container.mainContext.insert(museum)
    trip.flights.append(flight)
    trip.expenses.append(contentsOf: [dinner, museum])

    return ScrollView {
        TripBudgetView(trip: trip)
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .modelContainer(container)
}
