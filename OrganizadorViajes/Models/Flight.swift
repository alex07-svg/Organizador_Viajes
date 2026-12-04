//
//  Flight.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Modelo que representa una reserva de vuelo asociada a un viaje.
@Model
final class Flight {
    var id: UUID
    var airline: String
    var flightNumber: String
    var departureAirport: String
    var arrivalAirport: String
    var departureDate: Date
    var arrivalDate: Date
    var confirmationCode: String
    var seatNumber: String
    var cost: Double
    var notes: String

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
        self.trip = trip
    }

    /// Ruta formateada en mayúsculas, por ejemplo: "SCL → MAD".
    var routeLabel: String {
        "\(departureAirport.uppercased()) → \(arrivalAirport.uppercased())"
    }
}
