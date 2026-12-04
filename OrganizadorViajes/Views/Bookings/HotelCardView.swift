//
//  HotelCardView.swift
//  OrganizadorViajes
//

import SwiftUI

/// Tarjeta moderna estilo Apple para mostrar una reserva de hotel o alojamiento.
struct HotelCardView: View {
    let hotel: Hotel
    let currencyCode: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Cabecera con ícono, nombre, dirección y costo
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "bed.double.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(accentColor)
                    .frame(width: 36, height: 36)
                    .background(accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(hotel.name)
                        .font(.headline)
                        .lineLimit(2)

                    if !hotel.address.isEmpty {
                        Label(hotel.address, systemImage: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if hotel.cost > 0 {
                    Text(hotel.cost.formatted(.currency(code: currencyCode).precision(.fractionLength(0...2))))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accentColor)
                }
            }

            // Bloque de Check-in / Noches / Check-out
            HStack(spacing: 12) {
                dateColumn(title: "Check-in", date: hotel.checkInDate, alignment: .leading)

                Spacer()

                Text("\(hotel.nights) \(hotel.nights == 1 ? "noche" : "noches")")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(accentColor.opacity(0.12), in: Capsule())

                Spacer()

                dateColumn(title: "Check-out", date: hotel.checkOutDate, alignment: .trailing)
            }
            .padding(12)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Código de reserva y notas
            if !hotel.confirmationCode.isEmpty || !hotel.notes.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    if !hotel.confirmationCode.isEmpty {
                        HStack(spacing: 4) {
                            Text("Reserva:")
                                .foregroundStyle(.secondary)
                            Text(hotel.confirmationCode.uppercased())
                                .fontWeight(.semibold)
                                .monospaced()
                        }
                        .font(.caption)
                    }

                    if !hotel.notes.isEmpty {
                        Text(hotel.notes)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func dateColumn(title: String, date: Date, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)

            Text(date.formatted(.dateTime.day().month(.abbreviated).year()))
                .font(.caption.weight(.semibold))
        }
    }
}

#Preview {
    let checkIn = Calendar.current.date(byAdding: .day, value: 10, to: .now) ?? .now
    let checkOut = Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now

    HotelCardView(
        hotel: Hotel(
            name: "Hotel Gran Vía Boutique",
            address: "Calle Gran Vía 42, Madrid",
            checkInDate: checkIn,
            checkOutDate: checkOut,
            confirmationCode: "HTL-88392",
            cost: 640,
            notes: "Desayuno incluido. Check-in a partir de las 15:00."
        ),
        currencyCode: "EUR",
        accentColor: .indigo
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}
