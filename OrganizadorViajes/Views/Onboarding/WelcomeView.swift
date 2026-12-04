//
//  WelcomeView.swift
//  OrganizadorViajes
//

import SwiftUI

/// Pantalla única de bienvenida estilo Apple que presenta las funciones principales de Itinera
/// la primera vez que el usuario abre la aplicación.
struct WelcomeView: View {
    /// Acción cuando el usuario elige entrar directamente y explorar la app (con el viaje de ejemplo).
    let onExplore: () -> Void
    /// Acción cuando el usuario elige crear su primer viaje de inmediato.
    let onCreateTrip: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isContentVisible = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"

    private let features: [OnboardingFeature] = [
        OnboardingFeature(
            icon: "calendar.badge.clock",
            color: .indigo,
            title: "Itinerario y reservas",
            description: "Organiza actividades día a día y guarda tus vuelos y hoteles siempre a mano."
        ),
        OnboardingFeature(
            icon: "map.fill",
            color: .teal,
            title: "Mapa con rutas integradas",
            description: "Explora lugares favoritos y traza rutas a pie o en auto sin salir de la app."
        ),
        OnboardingFeature(
            icon: "chart.pie.fill",
            color: .orange,
            title: "Presupuesto y divisas",
            description: "Controla tus gastos por categoría con gráficos y tasas de cambio en vivo."
        ),
        OnboardingFeature(
            icon: "cloud.sun.fill",
            color: .blue,
            title: "Clima y portadas al instante",
            description: "Consulta el clima actual de cada destino con fotos automáticas de portada."
        )
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                headerSection
                featuresSection
            }
            .padding(.horizontal, 28)
            .padding(.top, 44)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(backgroundAccent)
        .safeAreaInset(edge: .bottom) {
            actionSection
        }
        .onAppear {
            if reduceMotion {
                isContentVisible = true
            } else {
                withAnimation(.easeOut(duration: 0.6)) {
                    isContentVisible = true
                }
            }
        }
    }

    // MARK: - Subvistas

    /// Degradado ambiental sutil en la parte superior inspirado en la paleta índigo y turquesa del ícono.
    private var backgroundAccent: some View {
        ZStack(alignment: .top) {
            Color(.systemBackground)

            LinearGradient(
                colors: [
                    Color.indigo.opacity(0.14),
                    Color.teal.opacity(0.08),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 320)
        }
        .ignoresSafeArea()
    }

    private var headerSection: some View {
        VStack(spacing: 16) {
            Image("ItineraLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: Color.indigo.opacity(0.28), radius: 16, y: 8)
                .accessibilityHidden(true)

            VStack(spacing: 6) {
                Text("Te damos la bienvenida a")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text("Itinera")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.indigo, .teal],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }

            Text("Todo lo que necesitas para planear, recorrer y disfrutar tus viajes en un solo lugar.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .opacity(isContentVisible ? 1 : 0)
        .offset(y: isContentVisible ? 0 : 12)
    }

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: 22) {
            ForEach(Array(features.enumerated()), id: \.element.id) { index, feature in
                featureRow(feature)
                    .opacity(isContentVisible ? 1 : 0)
                    .offset(y: isContentVisible ? 0 : 16)
                    .animation(
                        reduceMotion ? nil : .easeOut(duration: 0.5).delay(Double(index) * 0.08),
                        value: isContentVisible
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func featureRow(_ feature: OnboardingFeature) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: feature.icon)
                .font(.title2.weight(.semibold))
                .foregroundStyle(feature.color)
                .frame(width: 48, height: 48)
                .background(
                    feature.color.opacity(0.14),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(feature.title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(feature.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var actionSection: some View {
        VStack(spacing: 12) {
            Button {
                onExplore()
            } label: {
                Text("Empezar a explorar")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .adaptiveGlassProminentButtonStyle()
            .tint(.indigo)
            .controlSize(.large)

            Button {
                onCreateTrip()
            } label: {
                Label("Crear mi primer viaje", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .adaptiveGlassButtonStyle()
            .controlSize(.large)

            Text("Incluye un viaje de ejemplo a Ciudad de México para explorar.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.top, 2)
        }
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .background(.ultraThinMaterial)
    }
}

/// Modelo liviano para describir cada ventaja mostrada en la pantalla de bienvenida.
private struct OnboardingFeature: Identifiable {
    let id = UUID()
    let icon: String
    let color: Color
    let title: String
    let description: String
}

#Preview("Modo claro") {
    WelcomeView(onExplore: {}, onCreateTrip: {})
}

#Preview("Modo oscuro") {
    WelcomeView(onExplore: {}, onCreateTrip: {})
        .preferredColorScheme(.dark)
}
