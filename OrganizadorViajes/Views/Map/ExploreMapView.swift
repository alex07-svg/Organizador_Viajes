//
//  ExploreMapView.swift
//  OrganizadorViajes
//

import MapKit
import SwiftData
import SwiftUI

/// Pantalla principal de la pestaña Mapa: combina Apple Maps (MapKit), búsqueda en vivo y lugares favoritos.
struct ExploreMapView: View {
    @Query(sort: \FavoritePlace.createdAt, order: .reverse) private var favoritePlaces: [FavoritePlace]
    @Query(sort: \Hotel.checkInDate, order: .forward) private var hotels: [Hotel]
    @Environment(\.modelContext) private var modelContext

    @State private var searchViewModel = MapSearchViewModel()
    @State private var routeViewModel = MapRouteViewModel()
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var visibleRegion: MKCoordinateRegion?

    @State private var selectedCategory: PlaceCategory?
    @State private var selectedPlace: FavoritePlace?
    @State private var placeToEdit: FavoritePlace?
    @State private var searchResultToSave: SearchPlaceResult?
    @State private var isShowingFavoritesList = false
    @State private var isShowingRoutePlanner = false
    @State private var preselectedRouteOrigin: RouteWaypoint?
    @State private var preselectedRouteDestination: RouteWaypoint?

    private var filteredFavorites: [FavoritePlace] {
        guard let selectedCategory else { return favoritePlaces }
        return favoritePlaces.filter { $0.category == selectedCategory }
    }

    /// Hoteles guardados que tienen coordenadas válidas para mostrarse en el mapa y usarse en rutas.
    private var mappedHotels: [Hotel] {
        hotels.filter { $0.latitude != nil && $0.longitude != nil }
    }

    /// Todos los puntos disponibles (hoteles + lugares favoritos) para trazar rutas con `MKDirections`.
    private var availableWaypoints: [RouteWaypoint] {
        let hotelPoints = mappedHotels.compactMap { RouteWaypoint(hotel: $0) }
        let placePoints = favoritePlaces.map { RouteWaypoint(favoritePlace: $0) }
        return hotelPoints + placePoints
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                // Mapa interactivo nativo de Apple Maps
                mapCanvas

                // Panel superior flotante: buscador + filtros de categoría + lista de resultados
                VStack(spacing: 10) {
                    floatingSearchBar
                    categoryFilterBar

                    if !searchViewModel.results.isEmpty {
                        searchResultsPanel
                    } else if let errorMessage = searchViewModel.errorMessage {
                        errorBanner(message: errorMessage)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
            }
            .overlay(alignment: .bottom) {
                if routeViewModel.hasActiveSession {
                    RouteOverlayCard(
                        routeViewModel: routeViewModel,
                        onRecalculate: { recalculateActiveRoute() },
                        onSwap: { swapActiveRoute() },
                        onChangePoints: {
                            preselectedRouteOrigin = routeViewModel.origin
                            preselectedRouteDestination = routeViewModel.destination
                            isShowingRoutePlanner = true
                        },
                        onClose: {
                            withAnimation(.snappy) {
                                routeViewModel.clearRoute()
                            }
                        }
                    )
                    .padding(.horizontal)
                    .padding(.bottom, 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    bottomFavoritesBar
                        .padding(.horizontal)
                        .padding(.bottom, 14)
                }
            }
            .navigationTitle("Explorar")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $searchResultToSave) { result in
                FavoritePlaceFormView(searchResult: result)
            }
            .sheet(item: $selectedPlace) { place in
                FavoritePlaceDetailSheet(
                    place: place,
                    onEdit: {
                        placeToEdit = place
                    },
                    onPlanRoute: {
                        startRoutePlanning(to: place)
                    }
                )
            }
            .sheet(item: $placeToEdit) { place in
                FavoritePlaceFormView(placeToEdit: place)
            }
            .sheet(isPresented: $isShowingFavoritesList) {
                favoritesListSheet
            }
            .sheet(isPresented: $isShowingRoutePlanner) {
                RoutePlannerSheet(
                    waypoints: availableWaypoints,
                    initialOrigin: preselectedRouteOrigin,
                    initialDestination: preselectedRouteDestination,
                    initialMode: routeViewModel.transportMode
                ) { origin, destination, mode in
                    launchRoute(from: origin, to: destination, mode: mode)
                }
            }
        }
    }

    // MARK: - Mapa principal

    private var mapCanvas: some View {
        Map(position: $cameraPosition) {
            // Línea de ruta real calculada con MKDirections
            if let route = routeViewModel.activeRoute {
                MapPolyline(route.polyline)
                    .stroke(
                        routeViewModel.transportMode.tintColor,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
                    )
            }

            // Pines de hoteles guardados que cuentan con coordenadas
            ForEach(mappedHotels) { hotel in
                if let lat = hotel.latitude, let lon = hotel.longitude {
                    let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
                    Annotation(hotel.name, coordinate: coordinate) {
                        Button {
                            focusMap(on: coordinate)
                        } label: {
                            Image(systemName: "bed.double.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(Color.indigo.gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(.white, lineWidth: 2)
                                )
                                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Pines de tus lugares favoritos guardados en SwiftData
            ForEach(filteredFavorites) { place in
                Annotation(place.name, coordinate: place.coordinate) {
                    Button {
                        selectedPlace = place
                        focusMap(on: place.coordinate)
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: place.category.symbolName)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(
                                    place.isVisited ? Color.green.gradient : place.category.tintColor.gradient,
                                    in: Circle()
                                )
                                .overlay(
                                    Circle()
                                        .stroke(.white, lineWidth: 2)
                                )
                                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            // Marcadores temporales de la búsqueda actual en Apple Maps
            ForEach(searchViewModel.results) { result in
                Marker(result.name, systemImage: "plus.circle.fill", coordinate: result.coordinate)
                    .tint(.red)
            }
        }
        .mapControls {
            MapCompass()
            MapScaleView()
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            visibleRegion = context.region
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: - Buscador flotante y filtros

    private var floatingSearchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Buscar ciudad, museo, restaurante...", text: $searchViewModel.searchQuery)
                .submitLabel(.search)
                .onSubmit {
                    performSearch()
                }

            if searchViewModel.isSearching {
                ProgressView()
                    .controlSize(.small)
            } else if !searchViewModel.searchQuery.isEmpty {
                Button {
                    withAnimation(.snappy) {
                        searchViewModel.clearSearch()
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .adaptiveGlassSurface(in: Capsule())
    }

    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "Todos", systemImage: "heart.fill", tint: .pink, isSelected: selectedCategory == nil) {
                    withAnimation(.snappy) {
                        selectedCategory = nil
                    }
                }

                ForEach(PlaceCategory.allCases) { category in
                    filterChip(
                        title: category.displayName,
                        systemImage: category.symbolName,
                        tint: category.tintColor,
                        isSelected: selectedCategory == category
                    ) {
                        withAnimation(.snappy) {
                            selectedCategory = (selectedCategory == category) ? nil : category
                        }
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func filterChip(
        title: String,
        systemImage: String,
        tint: Color,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    isSelected ? AnyShapeStyle(tint) : AnyShapeStyle(.regularMaterial),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Panel de resultados de búsqueda

    private var searchResultsPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Resultados (\(searchViewModel.results.count))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Ocultar") {
                    withAnimation(.snappy) {
                        searchViewModel.results = []
                    }
                }
                .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(searchViewModel.results) { result in
                        HStack(spacing: 12) {
                            Image(systemName: result.suggestedCategory.symbolName)
                                .font(.subheadline)
                                .foregroundStyle(result.suggestedCategory.tintColor)
                                .frame(width: 32, height: 32)
                                .background(result.suggestedCategory.tintColor.opacity(0.14), in: Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(result.name)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                if !result.address.isEmpty {
                                    Text(result.address)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                focusMap(on: result.coordinate)
                            }

                            Button {
                                searchResultToSave = result
                            } label: {
                                Label("Guardar", systemImage: "heart.fill")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .tint(result.suggestedCategory.tintColor)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)

                        if result.id != searchViewModel.results.last?.id {
                            Divider()
                                .padding(.leading, 58)
                        }
                    }
                }
            }
            .frame(maxHeight: 230)
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
    }

    private func errorBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.caption)
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Barra inferior y hoja de lista de favoritos

    private var bottomFavoritesBar: some View {
        HStack(spacing: 10) {
            Button {
                isShowingFavoritesList = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(.pink)
                    Text("Favoritos (\(filteredFavorites.count))")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
            }
            .adaptiveGlassButtonStyle()

            Button {
                preselectedRouteOrigin = availableWaypoints.first
                preselectedRouteDestination = availableWaypoints.dropFirst().first
                isShowingRoutePlanner = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "point.topleft.down.to.point.bottomright.curvepath.fill")
                        .foregroundStyle(.blue)
                    Text("Ruta")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
            }
            .adaptiveGlassButtonStyle()

            if !filteredFavorites.isEmpty || !mappedHotels.isEmpty {
                Button {
                    withAnimation {
                        cameraPosition = .automatic
                    }
                } label: {
                    Image(systemName: "scope")
                        .font(.subheadline.weight(.semibold))
                        .padding(11)
                }
                .adaptiveGlassButtonStyle()
                .accessibilityLabel("Centrar en todos los pines")
            }
        }
    }

    private var favoritesListSheet: some View {
        NavigationStack {
            Group {
                if filteredFavorites.isEmpty {
                    ContentUnavailableView(
                        "Sin lugares favoritos",
                        systemImage: "mappin.slash.circle.fill",
                        description: Text("Usa la barra de búsqueda del mapa para encontrar monumentos, restaurantes o cafés y guardarlos aquí.")
                    )
                } else {
                    List {
                        ForEach(filteredFavorites) { place in
                            Button {
                                isShowingFavoritesList = false
                                focusMap(on: place.coordinate)
                                selectedPlace = place
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: place.category.symbolName)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(width: 36, height: 36)
                                        .background(place.category.tintColor.gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            Text(place.name)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.primary)
                                            if place.isVisited {
                                                Image(systemName: "checkmark.seal.fill")
                                                    .font(.caption)
                                                    .foregroundStyle(.green)
                                            }
                                        }

                                        if !place.address.isEmpty {
                                            Text(place.address)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }

                                        if let trip = place.trip {
                                            Text(trip.title)
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(trip.themeColor.color)
                                        }
                                    }

                                    Spacer()
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    deleteFavorite(place)
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Lugares Favoritos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        isShowingFavoritesList = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Acciones del mapa

    private func performSearch() {
        Task {
            await searchViewModel.search(in: visibleRegion)
            if let first = searchViewModel.results.first {
                focusMap(on: first.coordinate, spanDelta: 0.06)
            }
        }
    }

    private func focusMap(on coordinate: CLLocationCoordinate2D, spanDelta: CLLocationDegrees = 0.02) {
        withAnimation(.easeInOut(duration: 0.5)) {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: spanDelta, longitudeDelta: spanDelta)
                )
            )
        }
    }

    private func deleteFavorite(_ place: FavoritePlace) {
        if let trip = place.trip {
            trip.removeFavoritePlace(place)
        }
        modelContext.delete(place)
    }

    // MARK: - Acciones de rutas (MKDirections)

    /// Sugiere el hotel del mismo viaje (si existe) como origen y abre el planificador hacia `place`.
    private func startRoutePlanning(to place: FavoritePlace) {
        let targetWaypoint = RouteWaypoint(favoritePlace: place)
        let tripHotelOrigin = place.trip?.hotelsList.compactMap { RouteWaypoint(hotel: $0) }.first
        let fallbackOrigin = availableWaypoints.first { $0.id != targetWaypoint.id }

        if let suggestedOrigin = tripHotelOrigin ?? fallbackOrigin {
            launchRoute(from: suggestedOrigin, to: targetWaypoint, mode: routeViewModel.transportMode)
        } else {
            preselectedRouteOrigin = nil
            preselectedRouteDestination = targetWaypoint
            isShowingRoutePlanner = true
        }
    }

    private func launchRoute(from origin: RouteWaypoint, to destination: RouteWaypoint, mode: RouteTransportMode) {
        routeViewModel.origin = origin
        routeViewModel.destination = destination
        routeViewModel.transportMode = mode

        Task {
            await routeViewModel.calculateRoute()
            fitMapToActiveRoute()
        }
    }

    private func recalculateActiveRoute() {
        Task {
            await routeViewModel.calculateRoute()
            fitMapToActiveRoute()
        }
    }

    private func swapActiveRoute() {
        Task {
            await routeViewModel.swapEndpoints()
            fitMapToActiveRoute()
        }
    }

    private func fitMapToActiveRoute() {
        guard let boundingRect = routeViewModel.boundingCameraRect else { return }
        withAnimation(.easeInOut(duration: 0.55)) {
            cameraPosition = .rect(boundingRect)
        }
    }
}

#Preview {
    ExploreMapView()
        .modelContainer(for: [Trip.self, Hotel.self, FavoritePlace.self], inMemory: true)
}
