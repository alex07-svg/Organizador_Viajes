//
//  ExpenseFormView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Formulario modal para registrar un gasto nuevo o editar uno existente dentro de un viaje.
struct ExpenseFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let trip: Trip
    let expenseToEdit: Expense?

    @State private var title: String
    @State private var amount: Double
    @State private var date: Date
    @State private var category: ExpenseCategory
    @State private var notes: String

    init(trip: Trip, expenseToEdit: Expense? = nil) {
        self.trip = trip
        self.expenseToEdit = expenseToEdit

        _title = State(initialValue: expenseToEdit?.title ?? "")
        _amount = State(initialValue: expenseToEdit?.amount ?? 0)
        _date = State(initialValue: expenseToEdit?.date ?? .now)
        _category = State(initialValue: expenseToEdit?.category ?? .food)
        _notes = State(initialValue: expenseToEdit?.notes ?? "")
    }

    private var isEditing: Bool {
        expenseToEdit != nil
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && amount > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Detalle del gasto") {
                    TextField("Concepto (ej. Cena, metro, entradas)", text: $title)

                    HStack {
                        Text("Monto (\(trip.currency.rawValue))")
                        Spacer()
                        TextField(
                            "0",
                            value: $amount,
                            format: .number.precision(.fractionLength(0...2))
                        )
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                    }

                    DatePicker("Fecha", selection: $date, displayedComponents: .date)
                }

                Section("Categoría") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(ExpenseCategory.allCases) { option in
                            let isSelected = category == option
                            Button {
                                withAnimation(.snappy) {
                                    category = option
                                }
                            } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: option.symbolName)
                                        .font(.headline)
                                        .frame(width: 38, height: 38)
                                        .background(
                                            isSelected ? option.tintColor : option.tintColor.opacity(0.14),
                                            in: Circle()
                                        )
                                        .foregroundStyle(isSelected ? .white : option.tintColor)

                                    Text(option.displayName)
                                        .font(.caption2.weight(isSelected ? .semibold : .regular))
                                        .foregroundStyle(isSelected ? option.tintColor : .secondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(
                                    isSelected ? option.tintColor.opacity(0.1) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Notas") {
                    TextField("Método de pago, propina, observaciones...", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(isEditing ? "Editar gasto" : "Nuevo gasto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Actualizar" : "Guardar") {
                        saveExpense()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    private func saveExpense() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeAmount = max(amount, 0)

        if let existingExpense = expenseToEdit {
            existingExpense.title = cleanTitle
            existingExpense.amount = safeAmount
            existingExpense.date = date
            existingExpense.category = category
            existingExpense.notes = cleanNotes
        } else {
            let newExpense = Expense(
                title: cleanTitle,
                amount: safeAmount,
                date: date,
                category: category,
                notes: cleanNotes,
                trip: trip
            )
            modelContext.insert(newExpense)
            trip.expenses.append(newExpense)
        }

        dismiss()
    }
}

#Preview {
    let trip = Trip(
        title: "Escapada",
        destination: "Madrid",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 4, to: .now) ?? .now,
        currency: .eur
    )
    ExpenseFormView(trip: trip)
        .modelContainer(for: [Trip.self, Expense.self], inMemory: true)
}
