//
//  FavoritePlaceFormView.swift
//  OrganizadorViajes
//

import MapKit
import SwiftData
import SwiftUI

/// Extensión visual para asignar colores característicos a cada categoría de lugar favorito.
extension PlaceCategory {
    var tintColor: Color {
        switch self {
        case .landmark: .blue
        case .restaurant: .orange
        case .cafe: .brown
        case .museum: .purple
        case .nature: .green
        case .shopping: .pink
        case .other: .teal
        }
    }
}

/// Extensión de conveniencia para convertir latitud/longitud guardadas en SwiftData a `CLLocationCoordinate2D`.
extension FavoritePlace {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// Formulario modal para guardar un lugar encontrado en el mapa o editar un favorito existente.
struct FavoritePlaceFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Trip.startDate, order: .forward) private var trips: [Trip]

    let placeToEdit: FavoritePlace?
    let latitude: Double
    let longitude: Double

    @State private var name: String
    @State private var address: String
    @State private var category: PlaceCategory
    @State private var selectedTripID: UUID?
    @State private var isVisited: Bool
    @State private var notes: String

    /// Inicializador para guardar un nuevo resultado proveniente de `MKLocalSearch`.
    init(searchResult: SearchPlaceResult, preselectedTrip: Trip? = nil) {
        self.placeToEdit = nil
        self.latitude = searchResult.latitude
        self.longitude = searchResult.longitude

        _name = State(initialValue: searchResult.name)
        _address = State(initialValue: searchResult.address)
        _category = State(initialValue: searchResult.suggestedCategory)
        _selectedTripID = State(initialValue: preselectedTrip?.id)
        _isVisited = State(initialValue: false)
        _notes = State(initialValue: "")
    }

    /// Inicializador para editar un lugar favorito ya guardado en SwiftData.
    init(placeToEdit: FavoritePlace) {
        self.placeToEdit = placeToEdit
        self.latitude = placeToEdit.latitude
        self.longitude = placeToEdit.longitude

        _name = State(initialValue: placeToEdit.name)
        _address = State(initialValue: placeToEdit.address)
        _category = State(initialValue: placeToEdit.category)
        _selectedTripID = State(initialValue: placeToEdit.trip?.id)
        _isVisited = State(initialValue: placeToEdit.isVisited)
        _notes = State(initialValue: placeToEdit.notes)
    }

    private var isEditing: Bool {
        placeToEdit != nil
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var previewCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Mini mapa de vista previa con el pin del lugar
                Section {
                    Map(initialPosition: .region(
                        MKCoordinateRegion(
                            center: previewCoordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
                        )
                    )) {
                        Marker(name.isEmpty ? "Lugar" : name, systemImage: category.symbolName, coordinate: previewCoordinate)
                            .tint(category.tintColor)
                    }
                    .frame(height: 160)
                    .allowsHitTesting(false)
                    .listRowInsets(EdgeInsets())
                }

                Section("Información del lugar") {
                    TextField("Nombre del lugar", text: $name)
                    TextField("Dirección", text: $address)
                }

                Section("Categoría") {
                    Picker("Tipo de lugar", selection: $category) {
                        ForEach(PlaceCategory.allCases) { option in
                            Label(option.displayName, systemImage: option.symbolName)
                                .tag(option)
                        }
                    }
                }

                Section("Asociar a un viaje") {
                    Picker("Viaje", selection: $selectedTripID) {
                        Text("Ninguno (lista general)").tag(UUID?.none)
                        ForEach(trips) { trip in
                            Text(trip.title).tag(Optional(trip.id))
                        }
                    }

                    Toggle("Ya visité este lugar", isOn: $isVisited)
                }

                Section("Notas") {
                    TextField("Qué pedir, horarios, consejos...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle(isEditing ? "Editar favorito" : "Guardar favorito")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Actualizar" : "Guardar") {
                        savePlace()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    private func savePlace() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let linkedTrip = trips.first { $0.id == selectedTripID }

        if let existingPlace = placeToEdit {
            existingPlace.name = cleanName
            existingPlace.address = cleanAddress
            existingPlace.category = category
            existingPlace.isVisited = isVisited
            existingPlace.notes = cleanNotes
            existingPlace.trip = linkedTrip
        } else {
            let newPlace = FavoritePlace(
                name: cleanName,
                address: cleanAddress,
                category: category,
                latitude: latitude,
                longitude: longitude,
                notes: cleanNotes,
                isVisited: isVisited,
                trip: linkedTrip
            )
            modelContext.insert(newPlace)
            if let linkedTrip {
                linkedTrip.favoritePlaces.append(newPlace)
            }
        }

        dismiss()
    }
}

#Preview {
    FavoritePlaceFormView(
        searchResult: SearchPlaceResult(
            name: "Torre Eiffel",
            address: "Av. Gustave Eiffel, París, Francia",
            latitude: 48.8584,
            longitude: 2.2945,
            suggestedCategory: .landmark
        )
    )
    .modelContainer(for: [Trip.self, FavoritePlace.self], inMemory: true)
}
