//
//  RoutePlannerSheet.swift
//  OrganizadorViajes
//

import SwiftUI

/// Formulario modal para elegir Origen, Destino y modo de transporte antes de trazar una ruta en el mapa.
struct RoutePlannerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let waypoints: [RouteWaypoint]
    let initialOrigin: RouteWaypoint?
    let initialDestination: RouteWaypoint?
    let initialMode: RouteTransportMode
    let onCalculate: (RouteWaypoint, RouteWaypoint, RouteTransportMode) -> Void

    @State private var selectedOriginID: String
    @State private var selectedDestinationID: String
    @State private var selectedMode: RouteTransportMode

    init(
        waypoints: [RouteWaypoint],
        initialOrigin: RouteWaypoint? = nil,
        initialDestination: RouteWaypoint? = nil,
        initialMode: RouteTransportMode = .walking,
        onCalculate: @escaping (RouteWaypoint, RouteWaypoint, RouteTransportMode) -> Void
    ) {
        self.waypoints = waypoints
        self.initialOrigin = initialOrigin
        self.initialDestination = initialDestination
        self.initialMode = initialMode
        self.onCalculate = onCalculate

        let fallbackOrigin = initialOrigin ?? waypoints.first
        let fallbackDestination = initialDestination
            ?? waypoints.first(where: { $0.id != fallbackOrigin?.id })
            ?? waypoints.first

        _selectedOriginID = State(initialValue: fallbackOrigin?.id ?? "")
        _selectedDestinationID = State(initialValue: fallbackDestination?.id ?? "")
        _selectedMode = State(initialValue: initialMode)
    }

    private var selectedOrigin: RouteWaypoint? {
        waypoints.first { $0.id == selectedOriginID }
    }

    private var selectedDestination: RouteWaypoint? {
        waypoints.first { $0.id == selectedDestinationID }
    }

    private var canCalculate: Bool {
        guard let origin = selectedOrigin, let destination = selectedDestination else {
            return false
        }
        return origin.id != destination.id
    }

    var body: some View {
        NavigationStack {
            Group {
                if waypoints.count < 2 {
                    ContentUnavailableView(
                        "Necesitas al menos 2 puntos",
                        systemImage: "point.topleft.down.to.point.bottomright.curvepath",
                        description: Text("Guarda al menos 2 lugares favoritos (o un hotel con ubicación y un lugar favorito) para calcular una ruta real entre ellos.")
                    )
                } else {
                    Form {
                        Section("Puntos de la ruta") {
                            Picker("Origen", selection: $selectedOriginID) {
                                ForEach(waypoints) { point in
                                    Label("\(point.name) (\(point.kind.rawValue))", systemImage: point.symbolName)
                                        .tag(point.id)
                                }
                            }

                            Picker("Destino", selection: $selectedDestinationID) {
                                ForEach(waypoints) { point in
                                    Label("\(point.name) (\(point.kind.rawValue))", systemImage: point.symbolName)
                                        .tag(point.id)
                                }
                            }

                            Button {
                                withAnimation(.snappy) {
                                    let temp = selectedOriginID
                                    selectedOriginID = selectedDestinationID
                                    selectedDestinationID = temp
                                }
                            } label: {
                                Label("Intercambiar origen y destino", systemImage: "arrow.up.arrow.down")
                                    .font(.subheadline.weight(.medium))
                            }
                        }

                        Section("Modo de transporte") {
                            Picker("Transporte", selection: $selectedMode) {
                                ForEach(RouteTransportMode.allCases) { mode in
                                    Label(mode.displayName, systemImage: mode.symbolName)
                                        .tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        if !canCalculate {
                            Section {
                                Label("Elige dos lugares distintos para calcular el recorrido.", systemImage: "info.circle")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Planificar ruta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                if waypoints.count >= 2 {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Trazar") {
                            if let origin = selectedOrigin, let destination = selectedDestination {
                                dismiss()
                                onCalculate(origin, destination, selectedMode)
                            }
                        }
                        .fontWeight(.semibold)
                        .disabled(!canCalculate)
                    }
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
