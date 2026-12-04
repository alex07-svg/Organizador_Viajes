//
//  TripCardView.swift
//  OrganizadorViajes
//

import SwiftUI

/// Tarjeta visual estilo Apple que resume un viaje dentro de la lista principal.
struct TripCardView: View {
    let trip: Trip

    @State private var hasAttemptedAutoFetch = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Cabecera con foto del destino (o degradado temático como respaldo)
            headerSection

            // Cuerpo inferior con resumen rápido y progreso de presupuesto
            footerSection
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 4)
        // Si un viaje antiguo aún no tiene foto de portada, la busca automáticamente una sola vez.
        .task(id: trip.destination) {
            await fetchMissingCoverIfNeeded()
        }
    }

    // MARK: - Subvistas

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                // Ícono del viaje sobre fondo translúcido
                Image(systemName: trip.symbolName)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(.ultraThinMaterial, in: Circle())

                Spacer()

                // Insignia de estado ("En 14 días", "En curso", etc.)
                Text(trip.statusBadgeText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.black.opacity(0.35), in: Capsule())
            }

            Spacer(minLength: 16)

            VStack(alignment: .leading, spacing: 4) {
                Text(trip.title)
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .shadow(color: .black.opacity(0.3), radius: 2, y: 1)

                Label(trip.destination, systemImage: "mappin.and.ellipse")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.95))
                    .lineLimit(1)
                    .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
            }

            HStack(spacing: 12) {
                Label(trip.formattedDateRange, systemImage: "calendar")
                Spacer()
                Text("\(trip.durationInDays) \(trip.durationInDays == 1 ? "día" : "días")")
                    .fontWeight(.semibold)
            }
            .font(.caption)
            .foregroundStyle(.white.opacity(0.92))
            .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
        }
        .padding(18)
        .frame(minHeight: 175, alignment: .bottomLeading)
        .background {
            TripCoverBackgroundView(
                imageURLString: trip.coverImageURL,
                fallbackGradient: trip.themeColor.gradient
            )
        }
        .clipped()
    }

    private func fetchMissingCoverIfNeeded() async {
        guard trip.coverImageURL == nil, !hasAttemptedAutoFetch else { return }
        hasAttemptedAutoFetch = true

        let service = DestinationImageService()
        if let url = await service.fetchCoverImageURL(for: trip.destination) {
            trip.coverImageURL = url
        }
    }

    private var footerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Indicadores rápidos de reservas y actividades
            HStack(spacing: 16) {
                statPill(icon: "airplane", count: trip.flightsList.count, label: "Vuelos")
                statPill(icon: "bed.double.fill", count: trip.hotelsList.count, label: "Hoteles")
                statPill(icon: "checklist", count: trip.itineraryItemsList.count, label: "Planes")
                Spacer()
            }

            // Barra de presupuesto (solo si el usuario definió un límite)
            if trip.budgetLimit > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Presupuesto")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(trip.formattedAmount(trip.totalSpent)) / \(trip.formattedAmount(trip.budgetLimit))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(trip.remainingBudget < 0 ? .red : .primary)
                    }

                    ProgressView(value: min(trip.budgetProgress, 1.0))
                        .tint(trip.remainingBudget < 0 ? .red : trip.themeColor.color)
                }
            }
        }
        .padding(16)
    }

    private func statPill(icon: String, count: Int, label: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundStyle(trip.themeColor.color)
            Text("\(count) \(label)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    let sampleTrip = Trip(
        title: "Verano en Europa",
        destination: "Madrid y Barcelona, España",
        startDate: Calendar.current.date(byAdding: .day, value: 15, to: .now) ?? .now,
        endDate: Calendar.current.date(byAdding: .day, value: 24, to: .now) ?? .now,
        budgetLimit: 2500,
        currency: .eur,
        symbolName: "airplane",
        themeColor: .indigo
    )

    TripCardView(trip: sampleTrip)
        .padding()
        .background(Color(.systemGroupedBackground))
}
