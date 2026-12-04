//
//  TripBookingsView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Sección de Reservas dentro del detalle de un viaje: gestiona vuelos y hoteles.
struct TripBookingsView: View {
    @Environment(\.modelContext) private var modelContext

    let trip: Trip

    @State private var isShowingNewFlightSheet = false
    @State private var isShowingNewHotelSheet = false
    @State private var flightToEdit: Flight?
    @State private var hotelToEdit: Hotel?

    private var sortedFlights: [Flight] {
        trip.flightsList.sorted { $0.departureDate < $1.departureDate }
    }

    private var sortedHotels: [Hotel] {
        trip.hotelsList.sorted { $0.checkInDate < $1.checkInDate }
    }

    private var totalBookingsCost: Double {
        trip.totalFlightsCost + trip.totalHotelsCost
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Botones rápidos de acción con estilo moderno
            quickActionsRow

            // Resumen financiero de reservas (solo si existe algún costo registrado)
            if totalBookingsCost > 0 {
                bookingsTotalBanner
            }

            // Sección de Vuelos
            flightsSection

            // Sección de Hoteles
            hotelsSection
        }
        .sheet(isPresented: $isShowingNewFlightSheet) {
            FlightFormView(trip: trip)
        }
        .sheet(item: $flightToEdit) { flight in
            FlightFormView(trip: trip, flightToEdit: flight)
        }
        .sheet(isPresented: $isShowingNewHotelSheet) {
            HotelFormView(trip: trip)
        }
        .sheet(item: $hotelToEdit) { hotel in
            HotelFormView(trip: trip, hotelToEdit: hotel)
        }
    }

    // MARK: - Acciones rápidas y resumen

    private var quickActionsRow: some View {
        HStack(spacing: 12) {
            Button {
                isShowingNewFlightSheet = true
            } label: {
                Label("Agregar vuelo", systemImage: "airplane")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .adaptiveGlassProminentButtonStyle()
            .tint(trip.themeColor.color)

            Button {
                isShowingNewHotelSheet = true
            } label: {
                Label("Agregar hotel", systemImage: "bed.double.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .adaptiveGlassButtonStyle()
            .tint(trip.themeColor.color)
        }
    }

    private var bookingsTotalBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Total en reservas")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(trip.formattedAmount(totalBookingsCost))
                    .font(.headline)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("Vuelos: \(trip.formattedAmount(trip.totalFlightsCost))")
                Text("Hoteles: \(trip.formattedAmount(trip.totalHotelsCost))")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Vuelos

    private var flightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(
                title: "Vuelos",
                count: sortedFlights.count,
                systemImage: "airplane"
            )

            if sortedFlights.isEmpty {
                emptySectionCard(
                    message: "No tienes vuelos registrados en este viaje.",
                    buttonTitle: "Registrar vuelo",
                    action: { isShowingNewFlightSheet = true }
                )
            } else {
                ForEach(sortedFlights) { flight in
                    FlightCardView(
                        flight: flight,
                        currencyCode: trip.currency.rawValue,
                        accentColor: trip.themeColor.color
                    )
                    .onTapGesture {
                        flightToEdit = flight
                    }
                    .contextMenu {
                        Button {
                            flightToEdit = flight
                        } label: {
                            Label("Editar vuelo", systemImage: "pencil")
                        }

                        Button(role: .destructive) {
                            deleteFlight(flight)
                        } label: {
                            Label("Eliminar vuelo", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Hoteles

    private var hotelsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(
                title: "Hoteles y alojamientos",
                count: sortedHotels.count,
                systemImage: "bed.double.fill"
            )

            if sortedHotels.isEmpty {
                emptySectionCard(
                    message: "No tienes hoteles registrados en este viaje.",
                    buttonTitle: "Registrar hotel",
                    action: { isShowingNewHotelSheet = true }
                )
            } else {
                ForEach(sortedHotels) { hotel in
                    HotelCardView(
                        hotel: hotel,
                        currencyCode: trip.currency.rawValue,
                        accentColor: trip.themeColor.color
                    )
                    .onTapGesture {
                        hotelToEdit = hotel
                    }
                    .contextMenu {
                        Button {
                            hotelToEdit = hotel
                        } label: {
                            Label("Editar hotel", systemImage: "pencil")
                        }

                        Button(role: .destructive) {
                            deleteHotel(hotel)
                        } label: {
                            Label("Eliminar hotel", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Componentes reutilizables y borrado

    private func sectionHeader(title: String, count: Int, systemImage: String) -> some View {
        HStack {
            Label(title, systemImage: systemImage)
                .font(.headline)
            Spacer()
            Text("\(count)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color(.tertiarySystemFill), in: Capsule())
        }
    }

    private func emptySectionCard(message: String, buttonTitle: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 10) {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button(buttonTitle, action: action)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(trip.themeColor.color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func deleteFlight(_ flight: Flight) {
        NotificationService.cancelFlightReminder(flightID: flight.id)
        withAnimation {
            trip.removeFlight(flight)
            modelContext.delete(flight)
        }
    }

    private func deleteHotel(_ hotel: Hotel) {
        withAnimation {
            trip.removeHotel(hotel)
            modelContext.delete(hotel)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Trip.self, Flight.self, Hotel.self, configurations: config)

    let trip = Trip(
        title: "Verano en Europa",
        destination: "Madrid, España",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 8, to: .now) ?? .now,
        budgetLimit: 2500,
        currency: .eur,
        themeColor: .indigo
    )
    container.mainContext.insert(trip)

    return ScrollView {
        TripBookingsView(trip: trip)
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .environment(StoreManager())
    .modelContainer(container)
}
