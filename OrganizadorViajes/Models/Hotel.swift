//
//  Hotel.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Modelo que representa una reserva de alojamiento (hotel, Airbnb, hostal, etc.).
@Model
final class Hotel {
    var id: UUID = UUID()
    var name: String = ""
    var address: String = ""
    var checkInDate: Date = Date.now
    var checkOutDate: Date = Date.now
    var confirmationCode: String = ""
    var cost: Double = 0
    var notes: String = ""
    var latitude: Double?
    var longitude: Double?

    /// Relación inversa hacia el viaje al que pertenece este alojamiento.
    var trip: Trip?

    init(
        id: UUID = UUID(),
        name: String,
        address: String = "",
        checkInDate: Date,
        checkOutDate: Date,
        confirmationCode: String = "",
        cost: Double = 0,
        notes: String = "",
        latitude: Double? = nil,
        longitude: Double? = nil,
        trip: Trip? = nil
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.checkInDate = checkInDate
        self.checkOutDate = checkOutDate
        self.confirmationCode = confirmationCode
        self.cost = cost
        self.notes = notes
        self.latitude = latitude
        self.longitude = longitude
        self.trip = trip
    }

    /// Número de noches de estancia calculadas entre check-in y check-out (mínimo 1).
    var nights: Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: checkInDate)
        let end = calendar.startOfDay(for: checkOutDate)
        let difference = calendar.dateComponents([.day], from: start, to: end).day ?? 1
        return max(difference, 1)
    }
}
