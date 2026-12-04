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
    @Environment(StoreManager.self) private var storeManager

    /// Señal opcional enviada desde la bienvenida para abrir el formulario de creación de viaje al entrar.
    @Binding var shouldPresentNewTrip: Bool

    @State private var searchText = ""
    @State private var isShowingNewTripSheet = false
    @State private var tripToEdit: Trip?
    @State private var paywallFeature: ProFeature?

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
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        paywallFeature = .general
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "crown.fill")
                                .font(.caption2.weight(.bold))
                            Text(storeManager.isPro ? "PRO" : "Pro")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(storeManager.isPro ? .indigo : .white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            storeManager.isPro
                            ? AnyShapeStyle(Color.indigo.opacity(0.14))
                            : AnyShapeStyle(
                                LinearGradient(
                                    colors: [.indigo, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            ),
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(storeManager.isPro ? "Membresía Itinera Pro activa" : "Descubrir Itinera Pro")
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        handleNewTripTap()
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
            .sheet(item: $paywallFeature) { feature in
                PaywallView(highlightedFeature: feature)
            }
            .onAppear {
                if shouldPresentNewTrip {
                    shouldPresentNewTrip = false
                    handleNewTripTap()
                }
            }
            .onChange(of: shouldPresentNewTrip) { _, newValue in
                if newValue {
                    shouldPresentNewTrip = false
                    handleNewTripTap()
                }
            }
        }
    }

    // MARK: - Acciones

    private func handleNewTripTap() {
        if storeManager.canCreateTrip(currentTripCount: trips.count) {
            isShowingNewTripSheet = true
        } else {
            paywallFeature = .unlimitedTrips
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
                handleNewTripTap()
            } label: {
                Label("Crear primer viaje", systemImage: "plus")
                    .fontWeight(.semibold)
            }
            .adaptiveGlassProminentButtonStyle()
        }
    }

    private var tripsScrollList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                if !storeManager.isPro && trips.count >= StoreManager.freeTripLimit {
                    freePlanLimitBanner
                }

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

    private var freePlanLimitBanner: some View {
        Button {
            paywallFeature = .unlimitedTrips
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "crown.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(
                        LinearGradient(
                            colors: [.indigo, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("Plan gratuito (\(trips.count)/\(StoreManager.freeTripLimit) viajes)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Desbloquea viajes ilimitados, PDF y recordatorios con Pro.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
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
                        NotificationService.cancelAllReminders(for: trip)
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
        .environment(StoreManager())
        .modelContainer(container)
}

#Preview("Estado vacío") {
    TripsListView()
        .environment(StoreManager())
        .modelContainer(for: Trip.self, inMemory: true)
}
