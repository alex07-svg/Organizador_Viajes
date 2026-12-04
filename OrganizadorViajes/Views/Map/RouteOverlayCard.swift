//
//  RouteOverlayCard.swift
//  OrganizadorViajes
//

import MapKit
import SwiftUI

/// Tarjeta flotante estilo Apple Maps que muestra el resumen de la ruta activa (tiempo, distancia y pasos).
struct RouteOverlayCard: View {
    @Bindable var routeViewModel: MapRouteViewModel
    let onRecalculate: () -> Void
    let onSwap: () -> Void
    let onChangePoints: () -> Void
    let onClose: () -> Void

    @State private var isShowingStepsSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Cabecera con origen → destino y botón cerrar
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    if let origin = routeViewModel.origin, let destination = routeViewModel.destination {
                        HStack(spacing: 6) {
                            Image(systemName: origin.symbolName)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(origin.name)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        HStack(spacing: 6) {
                            Image(systemName: "arrow.turn.down.right")
                                .font(.caption2.bold())
                                .foregroundStyle(routeViewModel.transportMode.tintColor)
                            Text(destination.name)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                        }
                    }
                }

                Spacer()

                Button(action: onSwap) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.caption.weight(.semibold))
                        .frame(width: 30, height: 30)
                        .background(Color(.tertiarySystemFill), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Invertir ruta")

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .frame(width: 30, height: 30)
                        .background(Color(.tertiarySystemFill), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Cerrar ruta")
            }

            // Selector rápido de transporte (A pie / Auto)
            Picker("Transporte", selection: $routeViewModel.transportMode) {
                ForEach(RouteTransportMode.allCases) { mode in
                    Label(mode.displayName, systemImage: mode.symbolName).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: routeViewModel.transportMode) { _, _ in
                onRecalculate()
            }

            // Cuerpo dinámico: cargando, métricas de la ruta o error
            if routeViewModel.isCalculating {
                HStack(spacing: 10) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Calculando ruta con Apple Maps...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else if let travelTime = routeViewModel.formattedTravelTime,
                      let distance = routeViewModel.formattedDistance {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(travelTime)
                            .font(.title2.bold())
                            .foregroundStyle(routeViewModel.transportMode.tintColor)

                        HStack(spacing: 6) {
                            Text(distance)
                            if let routeName = routeViewModel.activeRoute?.name, !routeName.isEmpty {
                                Text("·")
                                Text("vía \(routeName)")
                                    .lineLimit(1)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if !routeViewModel.meaningfulSteps.isEmpty {
                        Button {
                            isShowingStepsSheet = true
                        } label: {
                            Label("Pasos", systemImage: "list.bullet")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .tint(routeViewModel.transportMode.tintColor)
                    }

                    Button {
                        onChangePoints()
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .accessibilityLabel("Cambiar puntos")
                }
            } else if let errorMessage = routeViewModel.errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.16), radius: 12, y: 4)
        .sheet(isPresented: $isShowingStepsSheet) {
            routeStepsSheet
        }
    }

    // MARK: - Hoja de indicaciones paso a paso (`MKRoute.Step`)

    private var routeStepsSheet: some View {
        NavigationStack {
            List {
                if let origin = routeViewModel.origin, let destination = routeViewModel.destination {
                    Section {
                        HStack {
                            Label(routeViewModel.transportMode.displayName, systemImage: routeViewModel.transportMode.symbolName)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(routeViewModel.transportMode.tintColor)
                            Spacer()
                            if let time = routeViewModel.formattedTravelTime,
                               let distance = routeViewModel.formattedDistance {
                                Text("\(time) · \(distance)")
                                    .font(.subheadline.weight(.semibold))
                            }
                        }
                        Text("De \(origin.name) a \(destination.name)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Indicaciones paso a paso") {
                    ForEach(Array(routeViewModel.meaningfulSteps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(routeViewModel.transportMode.tintColor, in: Circle())

                            VStack(alignment: .leading, spacing: 3) {
                                Text(step.instructions)
                                    .font(.subheadline)

                                if step.distance > 0 {
                                    Text(formatStepDistance(step.distance))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .navigationTitle("Indicaciones")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        isShowingStepsSheet = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func formatStepDistance(_ meters: CLLocationDistance) -> String {
        let measurement = Measurement(value: meters, unit: UnitLength.meters)
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .naturalScale
        formatter.numberFormatter.maximumFractionDigits = 1
        return formatter.string(from: measurement)
    }
}
