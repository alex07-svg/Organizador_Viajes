//
//  Flight.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Modelo que representa una reserva de vuelo asociada a un viaje.
@Model
final class Flight {
    var id: UUID = UUID()
    var airline: String = ""
    var flightNumber: String = ""
    var departureAirport: String = ""
    var arrivalAirport: String = ""
    var departureDate: Date = Date.now
    var arrivalDate: Date = Date.now
    var confirmationCode: String = ""
    var seatNumber: String = ""
    var cost: Double = 0
    var notes: String = ""
    /// Minutos de anticipación para el recordatorio local (0 = sin recordatorio).
    var reminderMinutesBefore: Int = 0

    /// Relación inversa hacia el viaje dueño de este vuelo.
    var trip: Trip?

    init(
        id: UUID = UUID(),
        airline: String,
        flightNumber: String,
        departureAirport: String,
        arrivalAirport: String,
        departureDate: Date,
        arrivalDate: Date,
        confirmationCode: String = "",
        seatNumber: String = "",
        cost: Double = 0,
        notes: String = "",
        reminderMinutesBefore: Int = 0,
        trip: Trip? = nil
    ) {
        self.id = id
        self.airline = airline
        self.flightNumber = flightNumber
        self.departureAirport = departureAirport
        self.arrivalAirport = arrivalAirport
        self.departureDate = departureDate
        self.arrivalDate = arrivalDate
        self.confirmationCode = confirmationCode
        self.seatNumber = seatNumber
        self.cost = cost
        self.notes = notes
        self.reminderMinutesBefore = reminderMinutesBefore
        self.trip = trip
    }

    /// Ruta formateada en mayúsculas, por ejemplo: "SCL → MAD".
    var routeLabel: String {
        "\(departureAirport.uppercased()) → \(arrivalAirport.uppercased())"
    }

    /// Indica si el usuario configuró un recordatorio para este vuelo.
    var hasReminder: Bool {
        reminderMinutesBefore > 0
    }

    /// Fecha y hora exacta en que debe dispararse el recordatorio del vuelo.
    var reminderDate: Date? {
        guard reminderMinutesBefore > 0 else { return nil }
        return Calendar.current.date(byAdding: .minute, value: -reminderMinutesBefore, to: departureDate)
    }
}
