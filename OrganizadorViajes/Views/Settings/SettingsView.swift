//
//  SettingsView.swift
//  OrganizadorViajes
//

import StoreKit
import SwiftUI
import UIKit
import UserNotifications

/// Pantalla de ajustes generales de Itinera: membresía Pro, notificaciones,
/// respaldo, documentación legal y créditos de servicios externos.
struct SettingsView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = true
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var isShowingPaywall = false
    @State private var isShowingManageSubscriptions = false
    @State private var restoreFeedbackMessage: String?

    var body: some View {
        NavigationStack {
            List {
                membershipSection
                notificationsAndStorageSection
                experienceSection
                legalAndCreditsSection
                versionFooterSection
            }
            .navigationTitle("Ajustes")
            .sheet(isPresented: $isShowingPaywall) {
                PaywallView(highlightedFeature: .general)
            }
            .manageSubscriptionsSheet(isPresented: $isShowingManageSubscriptions)
            .alert(
                "Compras",
                isPresented: Binding(
                    get: { restoreFeedbackMessage != nil },
                    set: { if !$0 { restoreFeedbackMessage = nil } }
                )
            ) {
                Button("Aceptar", role: .cancel) {}
            } message: {
                Text(restoreFeedbackMessage ?? "")
            }
            .task {
                await refreshNotificationStatus()
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    Task { await refreshNotificationStatus() }
                }
            }
        }
    }

    // MARK: - Secciones

    private var membershipSection: some View {
        Section("Itinera Pro") {
            Button {
                isShowingPaywall = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: storeManager.isPro ? "checkmark.seal.fill" : "crown.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(
                            LinearGradient(
                                colors: [.indigo, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(storeManager.isPro ? (storeManager.activePlanDisplayName ?? "Itinera Pro activo") : "Desbloquear Itinera Pro")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)

                        Text(
                            storeManager.isPro
                            ? "Tienes acceso a todas las funciones Pro."
                            : "Viajes ilimitados, PDF, recordatorios y plantillas."
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)

            if storeManager.hasActiveSubscription {
                Button {
                    isShowingManageSubscriptions = true
                } label: {
                    Label("Administrar suscripción", systemImage: "creditcard")
                }
            }

            Button {
                Task {
                    let restored = await storeManager.restorePurchases()
                    if restored {
                        restoreFeedbackMessage = "Tus compras de Itinera Pro se restauraron correctamente."
                    } else {
                        restoreFeedbackMessage = storeManager.errorMessage ?? "No encontramos compras activas asociadas a tu cuenta de Apple."
                    }
                }
            } label: {
                HStack {
                    Label("Restaurar compras", systemImage: "arrow.clockwise")
                    Spacer()
                    if storeManager.isRestoring {
                        ProgressView()
                            .controlSize(.small)
                    }
                }
            }
            .disabled(storeManager.isRestoring)
        }
    }

    private var notificationsAndStorageSection: some View {
        Section("Notificaciones y respaldo") {
            Button {
                handleNotificationAction()
            } label: {
                HStack {
                    Label("Recordatorios locales", systemImage: "bell.badge")
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(notificationStatusLabel)
                        .font(.subheadline)
                        .foregroundStyle(notificationStatusColor)
                }
            }

            HStack {
                Label("Almacenamiento", systemImage: "internaldrive")
                Spacer()
                Text("En este dispositivo")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var experienceSection: some View {
        Section("Experiencia") {
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    hasSeenOnboarding = false
                }
            } label: {
                Label("Ver pantalla de bienvenida", systemImage: "sparkles")
            }
        }
    }

    private var legalAndCreditsSection: some View {
        Section("Legal y créditos") {
            NavigationLink {
                LegalDocumentView()
            } label: {
                Label("Política de privacidad", systemImage: "hand.raised")
            }

            if let termsURL = AppLegalConfig.termsOfUseURL {
                Link(destination: termsURL) {
                    HStack {
                        Label("Términos de uso (EULA)", systemImage: "doc.text")
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            if let unsplashURL = AppLegalConfig.unsplashURL {
                Link(destination: unsplashURL) {
                    creditRow(title: "Fotos de destinos", provider: "Unsplash")
                }
            }

            if let openMeteoURL = AppLegalConfig.openMeteoURL {
                Link(destination: openMeteoURL) {
                    creditRow(title: "Datos meteorológicos", provider: "Open-Meteo")
                }
            }

            if let exchangeURL = AppLegalConfig.exchangeRateAPIURL {
                Link(destination: exchangeURL) {
                    creditRow(title: "Tasas de cambio", provider: "ExchangeRate-API")
                }
            }
        }
    }

    private var versionFooterSection: some View {
        Section {
            EmptyView()
        } footer: {
            VStack(spacing: 4) {
                Text("Itinera")
                    .font(.footnote.weight(.semibold))
                Text("Versión \(AppLegalConfig.formattedAppVersion)")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
        }
    }

    // MARK: - Helpers

    private func creditRow(title: String, provider: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            Text(provider)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Image(systemName: "arrow.up.right")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private var notificationStatusLabel: String {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral:
            "Activadas"
        case .denied:
            "Desactivadas"
        case .notDetermined:
            "Activar"
        @unknown default:
            "Configurar"
        }
    }

    private var notificationStatusColor: Color {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral:
            .green
        case .denied:
            .orange
        case .notDetermined:
            .indigo
        @unknown default:
            .secondary
        }
    }

    private func refreshNotificationStatus() async {
        notificationStatus = await NotificationService.authorizationStatus()
    }

    private func handleNotificationAction() {
        switch notificationStatus {
        case .notDetermined:
            Task {
                _ = await NotificationService.requestAuthorizationIfNeeded()
                await refreshNotificationStatus()
            }
        case .authorized, .provisional, .ephemeral, .denied:
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                openURL(settingsURL)
            }
        @unknown default:
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                openURL(settingsURL)
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(StoreManager())
}
