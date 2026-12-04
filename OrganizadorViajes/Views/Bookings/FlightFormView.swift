//
//  FlightFormView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Formulario modal para registrar un vuelo nuevo o editar uno existente dentro de un viaje.
struct FlightFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let trip: Trip
    let flightToEdit: Flight?

    @State private var airline: String
    @State private var flightNumber: String
    @State private var departureAirport: String
    @State private var arrivalAirport: String
    @State private var departureDate: Date
    @State private var arrivalDate: Date
    @State private var confirmationCode: String
    @State private var seatNumber: String
    @State private var cost: Double
    @State private var notes: String

    init(trip: Trip, flightToEdit: Flight? = nil) {
        self.trip = trip
        self.flightToEdit = flightToEdit

        let defaultDeparture = trip.startDate
        let defaultArrival = Calendar.current.date(byAdding: .hour, value: 3, to: defaultDeparture) ?? defaultDeparture

        _airline = State(initialValue: flightToEdit?.airline ?? "")
        _flightNumber = State(initialValue: flightToEdit?.flightNumber ?? "")
        _departureAirport = State(initialValue: flightToEdit?.departureAirport ?? "")
        _arrivalAirport = State(initialValue: flightToEdit?.arrivalAirport ?? "")
        _departureDate = State(initialValue: flightToEdit?.departureDate ?? defaultDeparture)
        _arrivalDate = State(initialValue: flightToEdit?.arrivalDate ?? defaultArrival)
        _confirmationCode = State(initialValue: flightToEdit?.confirmationCode ?? "")
        _seatNumber = State(initialValue: flightToEdit?.seatNumber ?? "")
        _cost = State(initialValue: flightToEdit?.cost ?? 0)
        _notes = State(initialValue: flightToEdit?.notes ?? "")
    }

    private var isEditing: Bool {
        flightToEdit != nil
    }

    private var canSave: Bool {
        !airline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !departureAirport.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !arrivalAirport.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Aerolínea y vuelo") {
                    TextField("Aerolínea (ej. LATAM, Iberia)", text: $airline)
                    TextField("Número de vuelo (ej. LA706)", text: $flightNumber)
                        .textInputAutocapitalization(.characters)
                }

                Section("Ruta") {
                    TextField("Aeropuerto origen (ej. SCL)", text: $departureAirport)
                        .textInputAutocapitalization(.characters)
                    TextField("Aeropuerto destino (ej. MAD)", text: $arrivalAirport)
                        .textInputAutocapitalization(.characters)
                }

                Section("Horarios") {
                    DatePicker("Salida", selection: $departureDate, displayedComponents: [.date, .hourAndMinute])
                        .onChange(of: departureDate) { _, newDeparture in
                            if arrivalDate < newDeparture {
                                arrivalDate = Calendar.current.date(byAdding: .hour, value: 2, to: newDeparture) ?? newDeparture
                            }
                        }

                    DatePicker("Llegada", selection: $arrivalDate, in: departureDate..., displayedComponents: [.date, .hourAndMinute])
                }

                Section("Detalles de reserva") {
                    TextField("Código de reserva (opcional)", text: $confirmationCode)
                        .textInputAutocapitalization(.characters)
                    TextField("Asiento (opcional, ej. 14A)", text: $seatNumber)
                        .textInputAutocapitalization(.characters)

                    HStack {
                        Text("Costo (\(trip.currency.rawValue))")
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
                    TextField("Terminal, equipaje, escalas...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle(isEditing ? "Editar vuelo" : "Nuevo vuelo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Actualizar" : "Guardar") {
                        saveFlight()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    private func saveFlight() {
        let cleanAirline = airline.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanFlightNumber = flightNumber.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanDeparture = departureAirport.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanArrival = arrivalAirport.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanConfirmation = confirmationCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanSeat = seatNumber.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeCost = max(cost, 0)

        if let existingFlight = flightToEdit {
            existingFlight.airline = cleanAirline
            existingFlight.flightNumber = cleanFlightNumber
            existingFlight.departureAirport = cleanDeparture
            existingFlight.arrivalAirport = cleanArrival
            existingFlight.departureDate = departureDate
            existingFlight.arrivalDate = arrivalDate
            existingFlight.confirmationCode = cleanConfirmation
            existingFlight.seatNumber = cleanSeat
            existingFlight.cost = safeCost
            existingFlight.notes = cleanNotes
        } else {
            let newFlight = Flight(
                airline: cleanAirline,
                flightNumber: cleanFlightNumber,
                departureAirport: cleanDeparture,
                arrivalAirport: cleanArrival,
                departureDate: departureDate,
                arrivalDate: arrivalDate,
                confirmationCode: cleanConfirmation,
                seatNumber: cleanSeat,
                cost: safeCost,
                notes: cleanNotes,
                trip: trip
            )
            modelContext.insert(newFlight)
            trip.flights.append(newFlight)
        }

        dismiss()
    }
}

#Preview {
    let sampleTrip = Trip(
        title: "Europa",
        destination: "Madrid",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
    )
    FlightFormView(trip: sampleTrip)
        .modelContainer(for: [Trip.self, Flight.self], inMemory: true)
}
