//
//  HotelFormView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Formulario modal para registrar un alojamiento nuevo o editar uno existente.
struct HotelFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let trip: Trip
    let hotelToEdit: Hotel?

    @State private var name: String
    @State private var address: String
    @State private var checkInDate: Date
    @State private var checkOutDate: Date
    @State private var confirmationCode: String
    @State private var cost: Double
    @State private var notes: String

    init(trip: Trip, hotelToEdit: Hotel? = nil) {
        self.trip = trip
        self.hotelToEdit = hotelToEdit

        let defaultCheckIn = trip.startDate
        let defaultCheckOut = max(
            trip.endDate,
            Calendar.current.date(byAdding: .day, value: 1, to: defaultCheckIn) ?? defaultCheckIn
        )

        _name = State(initialValue: hotelToEdit?.name ?? "")
        _address = State(initialValue: hotelToEdit?.address ?? "")
        _checkInDate = State(initialValue: hotelToEdit?.checkInDate ?? defaultCheckIn)
        _checkOutDate = State(initialValue: hotelToEdit?.checkOutDate ?? defaultCheckOut)
        _confirmationCode = State(initialValue: hotelToEdit?.confirmationCode ?? "")
        _cost = State(initialValue: hotelToEdit?.cost ?? 0)
        _notes = State(initialValue: hotelToEdit?.notes ?? "")
    }

    private var isEditing: Bool {
        hotelToEdit != nil
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Alojamiento") {
                    TextField("Nombre del hotel o Airbnb", text: $name)
                    TextField("Dirección (opcional)", text: $address)
                }

                Section("Estancia") {
                    DatePicker("Check-in", selection: $checkInDate, displayedComponents: .date)
                        .onChange(of: checkInDate) { _, newCheckIn in
                            if checkOutDate <= newCheckIn {
                                checkOutDate = Calendar.current.date(byAdding: .day, value: 1, to: newCheckIn) ?? newCheckIn
                            }
                        }

                    DatePicker("Check-out", selection: $checkOutDate, in: checkInDate..., displayedComponents: .date)
                }

                Section("Detalles de reserva") {
                    TextField("Código de confirmación (opcional)", text: $confirmationCode)
                        .textInputAutocapitalization(.characters)

                    HStack {
                        Text("Costo total (\(trip.currency.rawValue))")
                        Spacer()
                        TextField(
                            "0",
                            value: $cost,
                            format: .number.precision(.fractionLength(0...2))
                        )
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                    }
                }

                Section("Notas") {
                    TextField("Hora de check-in, desayuno, Wi-Fi...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle(isEditing ? "Editar hotel" : "Nuevo hotel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Actualizar" : "Guardar") {
                        saveHotel()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    private func saveHotel() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanConfirmation = confirmationCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeCost = max(cost, 0)

        if let existingHotel = hotelToEdit {
            existingHotel.name = cleanName
            existingHotel.address = cleanAddress
            existingHotel.checkInDate = checkInDate
            existingHotel.checkOutDate = checkOutDate
            existingHotel.confirmationCode = cleanConfirmation
            existingHotel.cost = safeCost
            existingHotel.notes = cleanNotes
        } else {
            let newHotel = Hotel(
                name: cleanName,
                address: cleanAddress,
                checkInDate: checkInDate,
                checkOutDate: checkOutDate,
                confirmationCode: cleanConfirmation,
                cost: safeCost,
                notes: cleanNotes,
                trip: trip
            )
            modelContext.insert(newHotel)
            trip.hotels.append(newHotel)
        }

        dismiss()
    }
}

#Preview {
    let sampleTrip = Trip(
        title: "Europa",
        destination: "Madrid",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 5, to: .now) ?? .now
    )
    HotelFormView(trip: sampleTrip)
        .modelContainer(for: [Trip.self, Hotel.self], inMemory: true)
}
