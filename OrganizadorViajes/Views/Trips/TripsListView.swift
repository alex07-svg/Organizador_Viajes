//
//  TripsListView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Pantalla principal donde el usuario visualiza, busca, crea y gestiona todos sus viajes.
struct TripsListView: View {
    // `@Query` consulta automáticamente SwiftData y actualiza la pantalla cuando cambia algún viaje.
    @Query(sort: \Trip.startDate, order: .forward) private var trips: [Trip]
    @Environment(\.modelContext) private var modelContext

    /// Señal opcional enviada desde la bienvenida para abrir el formulario de creación de viaje al entrar.
    @Binding var shouldPresentNewTrip: Bool

    @State private var searchText = ""
    @State private var isShowingNewTripSheet = false
    @State private var tripToEdit: Trip?

    init(shouldPresentNewTrip: Binding<Bool> = .constant(false)) {
        _shouldPresentNewTrip = shouldPresentNewTrip
    }

    /// Filtra los viajes según el texto escrito en la barra de búsqueda.
    private var filteredTrips: [Trip] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return trips }

        return trips.filter { trip in
            trip.title.localizedStandardContains(query) ||
            trip.destination.localizedStandardContains(query)
        }
    }

    private var upcomingTrips: [Trip] {
        filteredTrips.filter { !$0.isPast }
    }

    private var pastTrips: [Trip] {
        filteredTrips.filter { $0.isPast }
    }

    var body: some View {
        NavigationStack {
            Group {
                if trips.isEmpty {
                    emptyStateView
                } else if filteredTrips.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    tripsScrollList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Mis Viajes")
            .searchable(text: $searchText, prompt: "Buscar viajes o destinos")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isShowingNewTripSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                    .accessibilityLabel("Nuevo viaje")
                }
            }
            .sheet(isPresented: $isShowingNewTripSheet) {
                TripFormView()
            }
            .sheet(item: $tripToEdit) { trip in
                TripFormView(tripToEdit: trip)
            }
            .onAppear {
                if shouldPresentNewTrip {
                    shouldPresentNewTrip = false
                    isShowingNewTripSheet = true
                }
            }
            .onChange(of: shouldPresentNewTrip) { _, newValue in
                if newValue {
                    shouldPresentNewTrip = false
                    isShowingNewTripSheet = true
                }
            }
        }
    }

    // MARK: - Subvistas

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("Sin viajes todavía", systemImage: "airplane.circle.fill")
        } description: {
            Text("Organiza tus destinos, vuelos, hoteles, itinerarios y presupuestos en un solo lugar.")
        } actions: {
            Button {
                isShowingNewTripSheet = true
            } label: {
                Label("Crear primer viaje", systemImage: "plus")
                    .fontWeight(.semibold)
            }
            .buttonStyle(.glassProminent)
        }
    }

    private var tripsScrollList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                if !upcomingTrips.isEmpty {
                    tripSection(title: "Próximos y en curso", items: upcomingTrips)
                }

                if !pastTrips.isEmpty {
                    tripSection(title: "Viajes pasados", items: pastTrips)
                }
            }
            .padding()
        }
    }

    private func tripSection(title: String, items: [Trip]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            ForEach(items) { trip in
                NavigationLink {
                    TripDetailView(trip: trip)
                } label: {
                    TripCardView(trip: trip)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button {
                        tripToEdit = trip
                    } label: {
                        Label("Editar viaje", systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        withAnimation {
                            modelContext.delete(trip)
                        }
                    } label: {
                        Label("Eliminar viaje", systemImage: "trash")
                    }
                }
            }
        }
    }
}

#Preview("Con viajes de ejemplo") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Trip.self, configurations: config)

    let trip1 = Trip(
        title: "Escapada a Patagonia",
        destination: "Torres del Paine, Chile",
        startDate: Calendar.current.date(byAdding: .day, value: 10, to: .now) ?? .now,
        endDate: Calendar.current.date(byAdding: .day, value: 16, to: .now) ?? .now,
        budgetLimit: 1200,
        currency: .usd,
        symbolName: "mountain.2.fill",
        themeColor: .teal
    )

    let trip2 = Trip(
        title: "Verano en Italia",
        destination: "Roma y Florencia, Italia",
        startDate: Calendar.current.date(byAdding: .day, value: 45, to: .now) ?? .now,
        endDate: Calendar.current.date(byAdding: .day, value: 55, to: .now) ?? .now,
        budgetLimit: 2800,
        currency: .eur,
        symbolName: "airplane",
        themeColor: .indigo
    )

    container.mainContext.insert(trip1)
    container.mainContext.insert(trip2)

    return TripsListView()
        .modelContainer(container)
}

#Preview("Estado vacío") {
    TripsListView()
        .modelContainer(for: Trip.self, inMemory: true)
}
