//
//  PackingFormView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Formulario para crear o editar un artículo dentro de la lista de equipaje de un viaje.
struct PackingFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let trip: Trip
    let itemToEdit: PackingItem?

    @State private var name: String
    @State private var quantity: Int
    @State private var category: PackingCategory
    @State private var isPacked: Bool
    @State private var notes: String

    init(trip: Trip, itemToEdit: PackingItem? = nil) {
        self.trip = trip
        self.itemToEdit = itemToEdit
        _name = State(initialValue: itemToEdit?.name ?? "")
        _quantity = State(initialValue: itemToEdit?.quantity ?? 1)
        _category = State(initialValue: itemToEdit?.category ?? .clothing)
        _isPacked = State(initialValue: itemToEdit?.isPacked ?? false)
        _notes = State(initialValue: itemToEdit?.notes ?? "")
    }

    private var isEditing: Bool { itemToEdit != nil }

    private var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Artículo") {
                    TextField("Ej. Pasaporte, Chaqueta ligera, Cargador", text: $name)

                    Stepper(value: $quantity, in: 1...99) {
                        HStack {
                            Text("Cantidad")
                            Spacer()
                            Text("\(quantity)")
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Picker("Categoría", selection: $category) {
                        ForEach(PackingCategory.allCases) { option in
                            Label(option.displayName, systemImage: option.symbolName)
                                .tag(option)
                        }
                    }
                }

                Section("Estado") {
                    Toggle("Ya está en la maleta", isOn: $isPacked)
                        .tint(trip.themeColor.color)
                }

                Section("Notas (opcional)") {
                    TextField("Ej. Llevar en el equipaje de mano", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(isEditing ? "Editar artículo" : "Nuevo artículo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        saveItem()
                    }
                    .fontWeight(.semibold)
                    .disabled(!isFormValid)
                }
            }
        }
    }

    private func saveItem() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let itemToEdit {
            itemToEdit.name = trimmedName
            itemToEdit.quantity = quantity
            itemToEdit.category = category
            itemToEdit.isPacked = isPacked
            itemToEdit.notes = trimmedNotes
        } else {
            let newItem = PackingItem(
                name: trimmedName,
                quantity: quantity,
                category: category,
                isPacked: isPacked,
                notes: trimmedNotes,
                trip: trip
            )
            modelContext.insert(newItem)
            trip.addPackingItem(newItem)
        }

        dismiss()
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Trip.self, PackingItem.self, configurations: config)
    let trip = Trip(
        title: "Escapada a Patagonia",
        destination: "Torres del Paine, Chile",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 5, to: .now) ?? .now
    )
    container.mainContext.insert(trip)

    return PackingFormView(trip: trip)
        .modelContainer(container)
}
