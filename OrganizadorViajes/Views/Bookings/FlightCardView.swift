//
//  FlightCardView.swift
//  OrganizadorViajes
//

import SwiftUI

/// Tarjeta estilo pase de abordar (Apple Wallet) para visualizar un vuelo registrado.
struct FlightCardView: View {
    let flight: Flight
    let currencyCode: String
    let accentColor: Color

    /// Calcula la duración del vuelo en formato legible (ej. "12h 30m").
    private var formattedDuration: String? {
        let interval = flight.arrivalDate.timeIntervalSince(flight.departureDate)
        guard interval > 0 else { return nil }

        let totalMinutes = Int(interval / 60)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(minutes)m"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Cabecera: aerolínea, número de vuelo y costo
            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    Image(systemName: "airplane")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accentColor)
                        .frame(width: 30, height: 30)
                        .background(accentColor.opacity(0.14), in: Circle())

                    VStack(alignment: .leading, spacing: 1) {
                        Text(flight.airline)
                            .font(.subheadline.weight(.semibold))
                        if !flight.flightNumber.isEmpty {
                            Text(flight.flightNumber.uppercased())
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                if flight.cost > 0 {
                    Text(flight.cost.formatted(.currency(code: currencyCode).precision(.fractionLength(0...2))))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accentColor)
                }
            }

            // Ruta principal: Origen ---> Destino
            HStack(alignment: .center, spacing: 12) {
                airportColumn(
                    code: flight.departureAirport,
                    date: flight.departureDate,
                    alignment: .leading
                )

                VStack(spacing: 4) {
                    if let duration = formattedDuration {
                        Text(duration)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 6) {
                        Circle()
                            .fill(accentColor.opacity(0.4))
                            .frame(width: 6, height: 6)
                        Rectangle()
                            .fill(accentColor.opacity(0.3))
                            .frame(height: 1.5)
                        Image(systemName: "airplane")
                            .font(.caption2)
                            .foregroundStyle(accentColor)
                        Rectangle()
                            .fill(accentColor.opacity(0.3))
                            .frame(height: 1.5)
                        Circle()
                            .fill(accentColor)
                            .frame(width: 6, height: 6)
                    }
                }
                .frame(maxWidth: .infinity)

                airportColumn(
                    code: flight.arrivalAirport,
                    date: flight.arrivalDate,
                    alignment: .trailing
                )
            }

            // Metadatos adicionales (código de reserva, asiento, recordatorio y notas)
            if !flight.confirmationCode.isEmpty || !flight.seatNumber.isEmpty || flight.hasReminder || !flight.notes.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    if !flight.confirmationCode.isEmpty || !flight.seatNumber.isEmpty || flight.hasReminder {
                        HStack(spacing: 8) {
                            if !flight.confirmationCode.isEmpty {
                                infoBadge(label: "Reserva", value: flight.confirmationCode.uppercased())
                            }
                            if !flight.seatNumber.isEmpty {
                                infoBadge(label: "Asiento", value: flight.seatNumber.uppercased())
                            }
                            if flight.hasReminder {
                                reminderBadge
                            }
                            Spacer(minLength: 0)
                        }
                    }

                    if !flight.notes.isEmpty {
                        Text(flight.notes)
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

    // MARK: - Subvistas

    private func airportColumn(code: String, date: Date, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(code.uppercased())
                .font(.title2.bold().monospaced())

            Text(date.formatted(.dateTime.hour().minute()))
                .font(.subheadline.weight(.medium))

            Text(date.formatted(.dateTime.day().month(.abbreviated)))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func infoBadge(label: String, value: String) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .foregroundStyle(.secondary)
            Text(value)
                .fontWeight(.semibold)
                .monospaced()
        }
        .font(.caption)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.tertiarySystemFill), in: Capsule())
    }

    private var reminderBadge: some View {
        let isUpcoming = (flight.reminderDate ?? .distantPast) > Date.now
        return Label(
            ReminderLeadTime.shortLabel(forMinutes: flight.reminderMinutesBefore),
            systemImage: "bell.fill"
        )
        .font(.caption.weight(.semibold))
        .foregroundStyle(isUpcoming ? accentColor : .secondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            isUpcoming ? accentColor.opacity(0.14) : Color(.tertiarySystemFill),
            in: Capsule()
        )
    }
}

#Preview {
    let departure = Calendar.current.date(byAdding: .day, value: 10, to: .now) ?? .now
    let arrival = Calendar.current.date(byAdding: .hour, value: 13, to: departure) ?? departure

    FlightCardView(
        flight: Flight(
            airline: "LATAM Airlines",
            flightNumber: "LA706",
            departureAirport: "SCL",
            arrivalAirport: "MAD",
            departureDate: departure,
            arrivalDate: arrival,
            confirmationCode: "XK94PL",
            seatNumber: "14A",
            cost: 890,
            notes: "Terminal internacional, abordar 2 horas antes.",
            reminderMinutesBefore: ReminderLeadTime.threeHours.rawValue
        ),
        currencyCode: "USD",
        accentColor: .indigo
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}
