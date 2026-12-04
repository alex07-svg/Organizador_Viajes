//
//  TripDetailView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Secciones internas dentro de la pantalla de detalle de un viaje.
private enum TripDetailTab: String, CaseIterable, Identifiable {
    case overview = "Resumen"
    case bookings = "Reservas"
    case itinerary = "Itinerario"
    case packing = "Equipaje"
    case budget = "Presupuesto"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .overview: "rectangle.grid.2x2.fill"
        case .bookings: "airplane"
        case .itinerary: "checklist"
        case .packing: "suitcase.fill"
        case .budget: "creditcard.fill"
        }
    }
}

/// Pantalla de detalle de un viaje seleccionado.
/// Reúne el resumen general, vuelos y hoteles, itinerario y presupuesto del viaje.
struct TripDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var storeManager

    let trip: Trip

    @State private var selectedTab: TripDetailTab = .overview
    @State private var isShowingEditSheet = false
    @State private var isShowingPDFExportSheet = false
    @State private var isShowingDeleteAlert = false
    @State private var selectedFavoritePlace: FavoritePlace?
    @State private var favoritePlaceToEdit: FavoritePlace?
    @State private var paywallFeature: ProFeature?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                heroHeader

                // Barra horizontal de secciones para navegar sin truncar textos en pantallas compactas
                sectionTabBar

                // Contenido dinámico según la pestaña seleccionada
                Group {
                    switch selectedTab {
                    case .overview:
                        overviewSection
                    case .bookings:
                        TripBookingsView(trip: trip)
                    case .itinerary:
                        TripItineraryView(trip: trip)
                    case .packing:
                        TripPackingView(trip: trip)
                    case .budget:
                        TripBudgetView(trip: trip)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(trip.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    handlePDFExportTap()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Exportar viaje en PDF")

                Menu {
                    Button {
                        handlePDFExportTap()
                    } label: {
                        Label(
                            storeManager.isPro ? "Exportar viaje en PDF" : "Exportar viaje en PDF (Pro)",
                            systemImage: "doc.richtext"
                        )
                    }

                    Button {
                        isShowingEditSheet = true
                    } label: {
                        Label("Editar viaje", systemImage: "pencil")
                    }

                    Button {
                        Task { await refreshCoverImage() }
                    } label: {
                        Label("Actualizar foto de portada", systemImage: "photo.on.rectangle.angled")
                    }

                    Button(role: .destructive) {
                        isShowingDeleteAlert = true
                    } label: {
                        Label("Eliminar viaje", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $isShowingEditSheet) {
            TripFormView(tripToEdit: trip)
        }
        .sheet(isPresented: $isShowingPDFExportSheet) {
            TripPDFExportSheet(trip: trip)
        }
        .sheet(item: $paywallFeature) { feature in
            PaywallView(highlightedFeature: feature)
        }
        .sheet(item: $selectedFavoritePlace) { place in
            FavoritePlaceDetailSheet(place: place) {
                favoritePlaceToEdit = place
            }
        }
        .sheet(item: $favoritePlaceToEdit) { place in
            FavoritePlaceFormView(placeToEdit: place)
        }
        .alert("¿Eliminar este viaje?", isPresented: $isShowingDeleteAlert) {
            Button("Cancelar", role: .cancel) {}
            Button("Eliminar", role: .destructive) {
                NotificationService.cancelAllReminders(for: trip)
                modelContext.delete(trip)
                dismiss()
            }
        } message: {
            Text("Se eliminarán también los vuelos, hoteles, itinerario, equipaje y gastos asociados a \"\(trip.title)\".")
        }
    }

    private func handlePDFExportTap() {
        if storeManager.isPro {
            isShowingPDFExportSheet = true
        } else {
            paywallFeature = .pdfExport
        }
    }

    // MARK: - Selector de secciones

    private var sectionTabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TripDetailTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        withAnimation(.snappy) {
                            selectedTab = tab
                        }
                    } label: {
                        Label(tab.rawValue, systemImage: tab.symbolName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isSelected ? .white : .primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(
                                isSelected ? trip.themeColor.color : Color(.secondarySystemGroupedBackground),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 2)
        }
    }

    // MARK: - Cabecera principal

    private var heroHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: trip.symbolName)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(.ultraThinMaterial, in: Circle())

                Spacer()

                Text(trip.statusBadgeText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.35), in: Capsule())
            }

            Spacer(minLength: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(trip.title)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)

                Label(trip.destination, systemImage: "mappin.and.ellipse")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
            }

            HStack {
                Label(trip.formattedDateRange, systemImage: "calendar")
                Spacer()
                Label("\(trip.durationInDays) \(trip.durationInDays == 1 ? "día" : "días")", systemImage: "clock")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.white.opacity(0.92))
            .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
        }
        .padding(20)
        .frame(minHeight: 205, alignment: .bottomLeading)
        .background {
            TripCoverBackgroundView(
                imageURLString: trip.coverImageURL,
                fallbackGradient: trip.themeColor.gradient
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private func refreshCoverImage() async {
        let service = DestinationImageService()
        if let url = await service.fetchCoverImageURL(for: trip.destination, excluding: trip.coverImageURL) {
            trip.coverImageURL = url
        }
    }

    // MARK: - Sección Resumen

    private var overviewSection: some View {
        VStack(spacing: 16) {
            // Cuadrícula de métricas clave (2x2)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                metricCard(
                    title: "Vuelos",
                    value: "\(trip.flightsList.count)",
                    icon: "airplane",
                    tint: .blue
                )
                metricCard(
                    title: "Hoteles",
                    value: "\(trip.hotelsList.count)",
                    icon: "bed.double.fill",
                    tint: .indigo
                )
                metricCard(
                    title: "Actividades",
                    value: "\(trip.itineraryItemsList.count)",
                    icon: "checklist",
                    tint: .teal
                )
                metricCard(
                    title: "Favoritos",
                    value: "\(trip.favoritePlacesList.count)",
                    icon: "heart.fill",
                    tint: .pink
                )
            }

            // Clima actual del destino obtenido desde API real (Open-Meteo)
            DestinationWeatherCard(
                destination: trip.destination,
                accentColor: trip.themeColor.color
            )

            // Tarjeta de resumen de presupuesto
            budgetSummaryCard

            // Lugares favoritos asociados a este viaje (si existen)
            if !trip.favoritePlacesList.isEmpty {
                tripFavoritesCard
            }

            // Notas del viaje (si existen)
            if !trip.notes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Notas del viaje", systemImage: "note.text")
                        .font(.headline)

                    Text(trip.notes)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    private var tripFavoritesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Lugares favoritos guardados", systemImage: "heart.fill")
                .font(.headline)

            ForEach(trip.favoritePlacesList) { place in
                Button {
                    selectedFavoritePlace = place
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: place.category.symbolName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(place.category.tintColor.gradient, in: Circle())

                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            if !place.address.isEmpty {
                                Text(place.address)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func metricCard(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(value)
                .font(.title2.bold())

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var budgetSummaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Presupuesto (\(trip.currency.rawValue))", systemImage: "creditcard.fill")
                    .font(.headline)
                Spacer()
                Text(trip.formattedAmount(trip.totalSpent))
                    .font(.headline)
                    .foregroundStyle(trip.themeColor.color)
            }

            if trip.budgetLimit > 0 {
                ProgressView(value: min(trip.budgetProgress, 1.0))
                    .tint(trip.remainingBudget < 0 ? .red : trip.themeColor.color)

                HStack {
                    Text("Límite: \(trip.formattedAmount(trip.budgetLimit))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(
                        trip.remainingBudget >= 0
                        ? "Disponible: \(trip.formattedAmount(trip.remainingBudget))"
                        : "Excedido por: \(trip.formattedAmount(abs(trip.remainingBudget)))"
                    )
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(trip.remainingBudget < 0 ? .red : .green)
                }
            } else {
                Text("Aún no has definido un presupuesto límite. Toca el menú superior para editar el viaje.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        TripDetailView(
            trip: Trip(
                title: "Aventura en Japón",
                destination: "Tokio y Kioto, Japón",
                startDate: Calendar.current.date(byAdding: .day, value: 20, to: .now) ?? .now,
                endDate: Calendar.current.date(byAdding: .day, value: 32, to: .now) ?? .now,
                budgetLimit: 3200,
                currency: .usd,
                notes: "Revisar pasaporte, comprar JR Pass y reservar museo Ghibli.",
                symbolName: "airplane",
                themeColor: .pink
            )
        )
    }
    .environment(StoreManager())
    .modelContainer(for: [Trip.self, Flight.self, Hotel.self, ItineraryItem.self, FavoritePlace.self, Expense.self, PackingItem.self], inMemory: true)
}
