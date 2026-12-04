//
//  PaywallView.swift
//  OrganizadorViajes
//

import StoreKit
import SwiftUI

/// Hoja de presentación de Itinera Pro construida con StoreKit 2.
/// Muestra beneficios reales, planes con precios dinámicos del App Store y restauración de compras.
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(StoreManager.self) private var storeManager

    let highlightedFeature: ProFeature

    @State private var selectedProductID: String = ItineraProductID.yearly.rawValue
    @State private var isEligibleForIntroOffer = false
    @State private var isShowingManageSubscriptions = false
    @State private var isShowingPrivacyPolicy = false

    init(highlightedFeature: ProFeature = .general) {
        self.highlightedFeature = highlightedFeature
    }

    private var selectedProduct: Product? {
        storeManager.products.first { $0.id == selectedProductID } ?? storeManager.products.first
    }

    var body: some View {
        NavigationStack {
            Group {
                if storeManager.isPro {
                    activeMembershipView
                } else {
                    paywallContentView
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") {
                        dismiss()
                    }
                }
            }
            .manageSubscriptionsSheet(isPresented: $isShowingManageSubscriptions)
            .sheet(isPresented: $isShowingPrivacyPolicy) {
                NavigationStack {
                    LegalDocumentView(showCloseButton: true)
                }
            }
            .task {
                if storeManager.products.isEmpty {
                    await storeManager.loadProducts()
                }
                if let yearly = storeManager.yearlyProduct {
                    selectedProductID = yearly.id
                } else if let first = storeManager.products.first {
                    selectedProductID = first.id
                }
                await updateIntroOfferEligibility()
            }
            .onChange(of: selectedProductID) { _, _ in
                Task { await updateIntroOfferEligibility() }
            }
        }
    }

    // MARK: - Vista principal del Paywall

    private var paywallContentView: some View {
        ScrollView {
            VStack(spacing: 22) {
                heroHeader
                benefitsCard
                plansSection

                if let errorMessage = storeManager.errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                legalFooter
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .safeAreaInset(edge: .bottom) {
            purchaseActionBar
        }
    }

    private var heroHeader: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Image("ItineraLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: .indigo.opacity(0.25), radius: 12, y: 6)

                Image(systemName: "crown.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(
                        LinearGradient(
                            colors: [.orange, .pink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Circle()
                    )
                    .offset(x: 6, y: 6)
            }

            Text("ITINERA PRO")
                .font(.caption.weight(.bold))
                .tracking(1.4)
                .foregroundStyle(.indigo)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.indigo.opacity(0.12), in: Capsule())

            Text(highlightedFeature.headline)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text(highlightedFeature.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    private var benefitsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            benefitRow(
                icon: "infinity",
                tint: .indigo,
                title: "Viajes ilimitados",
                subtitle: "Organiza todos tus viajes pasados, actuales y futuros sin límite de \(StoreManager.freeTripLimit)."
            )
            Divider()
            benefitRow(
                icon: "doc.richtext.fill",
                tint: .blue,
                title: "Exportación en PDF",
                subtitle: "Genera y comparte guías limpias con itinerario, vuelos, hoteles, maleta y presupuesto."
            )
            Divider()
            benefitRow(
                icon: "bell.badge.fill",
                tint: .orange,
                title: "Recordatorios inteligentes",
                subtitle: "Recibe alertas previas antes de tus vuelos y actividades programadas."
            )
            Divider()
            benefitRow(
                icon: "sparkles",
                tint: .teal,
                title: "Plantillas rápidas de equipaje",
                subtitle: "Carga listas sugeridas para playa, ciudad o montaña en un solo toque."
            )
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func benefitRow(icon: String, tint: Color, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Selector de planes StoreKit 2

    @ViewBuilder
    private var plansSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Elige tu plan")
                .font(.headline)
                .padding(.horizontal, 4)

            if storeManager.isLoadingProducts && storeManager.products.isEmpty {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Cargando planes del App Store...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else if storeManager.products.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.title2)
                        .foregroundStyle(.secondary)

                    Text("Planes no disponibles ahora")
                        .font(.subheadline.weight(.semibold))

                    Text("Asegúrate de tener conexión o el archivo `Products.storekit` activo en el esquema de Xcode.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    Button("Reintentar") {
                        Task { await storeManager.loadProducts() }
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                VStack(spacing: 10) {
                    ForEach(storeManager.products, id: \.id) { product in
                        planCard(for: product)
                    }
                }
            }
        }
    }

    private func planCard(for product: Product) -> some View {
        let isSelected = selectedProduct?.id == product.id
        let badgeText = planBadge(for: product)

        return Button {
            withAnimation(.snappy) {
                selectedProductID = product.id
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .indigo : .secondary)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(planTitle(for: product))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)

                        if let badgeText {
                            Text(badgeText)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(
                                    product.id == ItineraProductID.yearly.rawValue ? Color.indigo : Color.teal,
                                    in: Capsule()
                                )
                        }
                    }

                    Text(planSubtitle(for: product))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(product.displayPrice)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if let periodLabel = billingPeriodLabel(for: product) {
                        Text(periodLabel)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(14)
            .background(
                isSelected ? Color.indigo.opacity(0.08) : Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? Color.indigo : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var purchaseActionBar: some View {
        VStack(spacing: 10) {
            Button {
                guard let product = selectedProduct else { return }
                Task {
                    let success = await storeManager.purchase(product)
                    if success {
                        dismiss()
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    if storeManager.isPurchasing {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(primaryButtonTitle)
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .adaptiveGlassProminentButtonStyle()
            .tint(.indigo)
            .controlSize(.large)
            .disabled(selectedProduct == nil || storeManager.isPurchasing || storeManager.isRestoring)

            Button {
                Task {
                    let restored = await storeManager.restorePurchases()
                    if restored {
                        dismiss()
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    if storeManager.isRestoring {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Text("Restaurar compras")
                        .font(.footnote.weight(.medium))
                }
            }
            .foregroundStyle(.secondary)
            .disabled(storeManager.isPurchasing || storeManager.isRestoring)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
    }

    private var legalFooter: some View {
        VStack(spacing: 10) {
            Text("El pago se cargará a tu cuenta de Apple al confirmar la compra. Las suscripciones se renuevan automáticamente salvo que se cancelen al menos 24 horas antes del final del periodo actual. Puedes administrar o cancelar tu suscripción en cualquier momento desde los Ajustes de tu cuenta de Apple.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 4)

            HStack(spacing: 14) {
                Button("Política de privacidad") {
                    isShowingPrivacyPolicy = true
                }

                Text("·")
                    .foregroundStyle(.tertiary)

                if let termsURL = AppLegalConfig.termsOfUseURL {
                    Link("Términos de uso", destination: termsURL)
                }
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Vista cuando el usuario ya es Pro

    private var activeMembershipView: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(.indigo.gradient)

            VStack(spacing: 6) {
                Text("Ya tienes Itinera Pro")
                    .font(.title2.bold())

                if let activePlan = storeManager.activePlanDisplayName {
                    Text(activePlan)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.indigo)
                }

                Text("Disfrutas de viajes ilimitados, exportación en PDF, recordatorios inteligentes y plantillas rápidas de equipaje.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 24)

            if storeManager.hasActiveSubscription {
                Button {
                    isShowingManageSubscriptions = true
                } label: {
                    Label("Administrar suscripción", systemImage: "creditcard")
                        .font(.subheadline.weight(.semibold))
                }
                .adaptiveGlassButtonStyle()
                .tint(.indigo)
            }

            Spacer()

            Button("Listo") {
                dismiss()
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .adaptiveGlassProminentButtonStyle()
            .tint(.indigo)
            .controlSize(.large)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
    }

    // MARK: - Helpers de presentación

    private var primaryButtonTitle: String {
        guard let product = selectedProduct else {
            return "Continuar"
        }

        if product.id == ItineraProductID.lifetime.rawValue {
            return "Desbloquear de por vida · \(product.displayPrice)"
        }

        if isEligibleForIntroOffer,
           let intro = product.subscription?.introductoryOffer,
           intro.paymentMode == .freeTrial {
            return "Probar gratis · Luego \(product.displayPrice)\(shortPeriodSuffix(for: product))"
        }

        return "Continuar · \(product.displayPrice)\(shortPeriodSuffix(for: product))"
    }

    private func planTitle(for product: Product) -> String {
        switch ItineraProductID(rawValue: product.id) {
        case .yearly: "Plan Anual"
        case .monthly: "Plan Mensual"
        case .lifetime: "Acceso de por vida"
        case nil: product.displayName
        }
    }

    private func planBadge(for product: Product) -> String? {
        switch ItineraProductID(rawValue: product.id) {
        case .yearly:
            if let savings = storeManager.yearlySavingsPercentage, savings > 0 {
                return "Ahorra \(savings)%"
            }
            return "Recomendado"
        case .lifetime:
            return "Pago único"
        case .monthly, nil:
            return nil
        }
    }

    private func planSubtitle(for product: Product) -> String {
        switch ItineraProductID(rawValue: product.id) {
        case .yearly:
            return "Incluye 7 días de prueba gratis. Cancela cuando quieras."
        case .monthly:
            return "Flexibilidad total mes a mes con 7 días de prueba."
        case .lifetime:
            return "Paga una sola vez y disfruta Itinera Pro para siempre."
        case nil:
            return product.description
        }
    }

    private func billingPeriodLabel(for product: Product) -> String? {
        switch ItineraProductID(rawValue: product.id) {
        case .yearly: "al año"
        case .monthly: "al mes"
        case .lifetime: "una vez"
        case nil: nil
        }
    }

    private func shortPeriodSuffix(for product: Product) -> String {
        switch ItineraProductID(rawValue: product.id) {
        case .yearly: "/año"
        case .monthly: "/mes"
        case .lifetime, nil: ""
        }
    }

    private func updateIntroOfferEligibility() async {
        guard let subscription = selectedProduct?.subscription else {
            isEligibleForIntroOffer = false
            return
        }
        isEligibleForIntroOffer = await subscription.isEligibleForIntroOffer
    }
}

#Preview {
    PaywallView(highlightedFeature: .pdfExport)
        .environment(StoreManager())
}
