//
//  ItineraryFormView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Formulario modal para crear una actividad nueva o editar una existente en el itinerario.
struct ItineraryFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let trip: Trip
    let itemToEdit: ItineraryItem?

    @State private var title: String
    @State private var date: Date
    @State private var locationName: String
    @State private var category: ItineraryCategory
    @State private var notes: String
    @State private var isCompleted: Bool

    init(trip: Trip, defaultDate: Date? = nil, itemToEdit: ItineraryItem? = nil) {
        self.trip = trip
        self.itemToEdit = itemToEdit

        let baseDay = defaultDate ?? trip.startDate
        let suggestedDate = Calendar.current.date(
            bySettingHour: 10,
            minute: 0,
            second: 0,
            of: baseDay
        ) ?? baseDay

        _title = State(initialValue: itemToEdit?.title ?? "")
        _date = State(initialValue: itemToEdit?.date ?? suggestedDate)
        _locationName = State(initialValue: itemToEdit?.locationName ?? "")
        _category = State(initialValue: itemToEdit?.category ?? .sightseeing)
        _notes = State(initialValue: itemToEdit?.notes ?? "")
        _isCompleted = State(initialValue: itemToEdit?.isCompleted ?? false)
    }

    private var isEditing: Bool {
        itemToEdit != nil
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Actividad") {
                    TextField("Título (ej. Tour por el centro histórico)", text: $title)
                    TextField("Lugar o dirección (opcional)", text: $locationName)
                }

                Section("Fecha y hora") {
                    DatePicker("Cuándo", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }

                Section("Categoría") {
                    categoryGrid
                }

                if isEditing {
                    Section("Estado") {
                        Toggle("Actividad completada", isOn: $isCompleted)
                    }
                }

                Section("Notas") {
                    TextField("Entradas, vestimenta, recomendaciones...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle(isEditing ? "Editar actividad" : "Nueva actividad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Actualizar" : "Guardar") {
                        saveItem()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    // MARK: - Selector visual de categorías

    private var categoryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(ItineraryCategory.allCases) { option in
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

    // MARK: - Persistencia con SwiftData

    private func saveItem() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLocation = locationName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existingItem = itemToEdit {
            existingItem.title = cleanTitle
            existingItem.date = date
            existingItem.locationName = cleanLocation
            existingItem.category = category
            existingItem.notes = cleanNotes
            existingItem.isCompleted = isCompleted
        } else {
            let newItem = ItineraryItem(
                title: cleanTitle,
                date: date,
                locationName: cleanLocation,
                category: category,
                notes: cleanNotes,
                isCompleted: isCompleted,
                trip: trip
            )
            modelContext.insert(newItem)
            trip.itineraryItems.append(newItem)
        }

        dismiss()
    }
}

#Preview {
    let sampleTrip = Trip(
        title: "Escapada a Madrid",
        destination: "Madrid, España",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 4, to: .now) ?? .now
    )
    ItineraryFormView(trip: sampleTrip)
        .modelContainer(for: [Trip.self, ItineraryItem.self], inMemory: true)
}
