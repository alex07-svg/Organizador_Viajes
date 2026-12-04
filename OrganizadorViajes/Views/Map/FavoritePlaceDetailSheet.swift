//
//  FavoritePlaceDetailSheet.swift
//  OrganizadorViajes
//

import MapKit
import SwiftData
import SwiftUI

/// Hoja de detalle estilo Apple Maps para inspeccionar, abrir en Mapas, editar o eliminar un lugar favorito.
struct FavoritePlaceDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let place: FavoritePlace
    let onEdit: () -> Void
    var onPlanRoute: (() -> Void)? = nil

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                // Cabecera con ícono de categoría, título y dirección
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: place.category.symbolName)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(place.category.tintColor.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(place.name)
                            .font(.title3.bold())

                        Text(place.category.displayName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(place.category.tintColor)

                        if !place.address.isEmpty {
                            Text(place.address)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()
                }

                // Insignias de estado (viaje asociado y visitado)
                HStack(spacing: 10) {
                    if let trip = place.trip {
                        Label(trip.title, systemImage: trip.symbolName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(trip.themeColor.color)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(trip.themeColor.color.opacity(0.14), in: Capsule())
                    }

                    Button {
                        withAnimation(.snappy) {
                            place.isVisited.toggle()
                        }
                    } label: {
                        Label(
                            place.isVisited ? "Visitado" : "Pendiente por visitar",
                            systemImage: place.isVisited ? "checkmark.circle.fill" : "circle"
                        )
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(place.isVisited ? .green : .secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(.tertiarySystemFill), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                if !place.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Notas")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(place.notes)
                            .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                // Botones principales de acción
                VStack(spacing: 10) {
                    if let onPlanRoute {
                        Button {
                            dismiss()
                            onPlanRoute()
                        } label: {
                            Label("Trazar ruta en el mapa", systemImage: "point.topleft.down.to.point.bottomright.curvepath.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .adaptiveGlassProminentButtonStyle()
                        .tint(place.category.tintColor)
                    }

                    HStack(spacing: 12) {
                        Button {
                            openInAppleMaps()
                        } label: {
                            Label("Abrir en Mapas", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .adaptiveGlassButtonStyle()
                        .tint(place.category.tintColor)

                        Button {
                            dismiss()
                            onEdit()
                        } label: {
                            Label("Editar", systemImage: "pencil")
                                .font(.subheadline.weight(.semibold))
                                .padding(.vertical, 6)
                        }
                        .adaptiveGlassButtonStyle()
                    }
                }

                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .destructiveAction) {
                    Button(role: .destructive) {
                        deletePlace()
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func openInAppleMaps() {
        let mapItem: MKMapItem
        if #available(iOS 26.0, *) {
            let location = CLLocation(latitude: place.latitude, longitude: place.longitude)
            let address = place.address.isEmpty ? nil : MKAddress(fullAddress: place.address, shortAddress: nil)
            mapItem = MKMapItem(location: location, address: address)
        } else {
            let coordinate = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
            mapItem = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        }
        mapItem.name = place.name
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault
        ])
    }

    private func deletePlace() {
        if let trip = place.trip {
            trip.removeFavoritePlace(place)
        }
        modelContext.delete(place)
        dismiss()
    }
}

#Preview {
    FavoritePlaceDetailSheet(
        place: FavoritePlace(
            name: "Museo del Prado",
            address: "Retiro, 28014 Madrid, España",
            category: .museum,
            latitude: 40.4138,
            longitude: -3.6921,
            notes: "Entrada gratuita las últimas 2 horas de la tarde.",
            isVisited: false
        ),
        onEdit: {}
    )
    .modelContainer(for: [Trip.self, FavoritePlace.self], inMemory: true)
}
