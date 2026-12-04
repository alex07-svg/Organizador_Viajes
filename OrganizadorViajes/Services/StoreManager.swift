//
//  StoreManager.swift
//  OrganizadorViajes
//

import Foundation
import Observation
import StoreKit

/// Identificadores oficiales de productos In-App Purchase / Suscripciones de Itinera Pro.
/// Deben coincidir exactamente con `Products.storekit` (pruebas locales) y App Store Connect (producción).
enum ItineraProductID: String, CaseIterable, Identifiable, Sendable {
    case yearly = "ivancarrasco.OrganizadorViajes.pro.yearly"
    case monthly = "ivancarrasco.OrganizadorViajes.pro.monthly"
    case lifetime = "ivancarrasco.OrganizadorViajes.pro.lifetime"

    var id: String { rawValue }

    /// Orden preferido de presentación en el paywall.
    var displayOrder: Int {
        switch self {
        case .yearly: 0
        case .monthly: 1
        case .lifetime: 2
        }
    }
}

/// Funcionalidad específica que motivó la apertura del paywall para personalizar el mensaje.
enum ProFeature: String, Identifiable, Sendable {
    case general
    case unlimitedTrips
    case pdfExport
    case reminders
    case packingTemplates

    var id: String { rawValue }

    var headline: String {
        switch self {
        case .general:
            "Desbloquea Itinera Pro"
        case .unlimitedTrips:
            "Crea viajes sin límites"
        case .pdfExport:
            "Exporta tus viajes en PDF"
        case .reminders:
            "Activa recordatorios inteligentes"
        case .packingTemplates:
            "Usa plantillas rápidas de equipaje"
        }
    }

    var subtitle: String {
        switch self {
        case .general:
            "Planifica cada aventura sin restricciones con herramientas diseñadas para viajeros."
        case .unlimitedTrips:
            "El plan gratuito incluye hasta \(StoreManager.freeTripLimit) viajes. Pasa a Pro para organizar todos tus destinos."
        case .pdfExport:
            "Genera guías completas con tu itinerario, reservas, maleta y presupuesto listas para compartir o imprimir."
        case .reminders:
            "Recibe notificaciones locales antes de tus vuelos y actividades para no perder ningún detalle."
        case .packingTemplates:
            "Carga listas base de playa, ciudad o montaña en un toque y prepárate en segundos."
        }
    }
}

/// Gestor central de compras y suscripciones basado en StoreKit 2 (`async/await` y `@Observable`).
@MainActor
@Observable
final class StoreManager {
    /// Cantidad máxima de viajes permitidos en el plan gratuito.
    static let freeTripLimit = 2

    private(set) var products: [Product] = []
    private(set) var purchasedProductIDs: Set<String> = []
    private(set) var isLoadingProducts = false
    private(set) var isPurchasing = false
    private(set) var isRestoring = false
    var errorMessage: String?

    @ObservationIgnored
    private var transactionListenerTask: Task<Void, Never>?

    init() {
        transactionListenerTask = listenForTransactions()
        Task { [weak self] in
            await self?.loadProducts()
            await self?.refreshEntitlements()
        }
    }

    deinit {
        transactionListenerTask?.cancel()
    }

    // MARK: - Estado Pro y acceso rápido a productos

    /// Indica si el usuario cuenta con una suscripción activa o compra de por vida de Itinera Pro.
    var isPro: Bool {
        !purchasedProductIDs.isEmpty
    }

    var yearlyProduct: Product? {
        products.first { $0.id == ItineraProductID.yearly.rawValue }
    }

    var monthlyProduct: Product? {
        products.first { $0.id == ItineraProductID.monthly.rawValue }
    }

    var lifetimeProduct: Product? {
        products.first { $0.id == ItineraProductID.lifetime.rawValue }
    }

    /// Nombre legible del plan activo del usuario (si posee Itinera Pro).
    var activePlanDisplayName: String? {
        if purchasedProductIDs.contains(ItineraProductID.lifetime.rawValue) {
            return lifetimeProduct?.displayName ?? "Itinera Pro de por vida"
        }
        if purchasedProductIDs.contains(ItineraProductID.yearly.rawValue) {
            return yearlyProduct?.displayName ?? "Itinera Pro Anual"
        }
        if purchasedProductIDs.contains(ItineraProductID.monthly.rawValue) {
            return monthlyProduct?.displayName ?? "Itinera Pro Mensual"
        }
        return nil
    }

    /// Indica si el usuario tiene acceso a una suscripción auto-renovable (útil para mostrar "Administrar suscripción").
    var hasActiveSubscription: Bool {
        purchasedProductIDs.contains(ItineraProductID.yearly.rawValue) ||
        purchasedProductIDs.contains(ItineraProductID.monthly.rawValue)
    }

    /// Verifica si el usuario puede crear un viaje nuevo considerando el límite del plan gratuito.
    func canCreateTrip(currentTripCount: Int) -> Bool {
        isPro || currentTripCount < Self.freeTripLimit
    }

    /// Porcentaje de ahorro del plan anual frente a 12 meses del plan mensual, calculado con precios reales de StoreKit.
    var yearlySavingsPercentage: Int? {
        guard let monthly = monthlyProduct, let yearly = yearlyProduct else { return nil }
        let twelveMonths = NSDecimalNumber(decimal: monthly.price * 12).doubleValue
        let yearlyPrice = NSDecimalNumber(decimal: yearly.price).doubleValue
        guard twelveMonths > 0, yearlyPrice < twelveMonths else { return nil }
        let savings = ((twelveMonths - yearlyPrice) / twelveMonths) * 100
        return Int(savings.rounded())
    }

    // MARK: - Carga de catálogo

    func loadProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        errorMessage = nil

        do {
            let ids = ItineraProductID.allCases.map(\.rawValue)
            let fetchedProducts = try await Product.products(for: ids)
            products = fetchedProducts.sorted { lhs, rhs in
                let lhsOrder = ItineraProductID(rawValue: lhs.id)?.displayOrder ?? 99
                let rhsOrder = ItineraProductID(rawValue: rhs.id)?.displayOrder ?? 99
                return lhsOrder < rhsOrder
            }
        } catch {
            errorMessage = "No se pudieron cargar los planes en este momento. Intenta nuevamente."
        }

        isLoadingProducts = false
    }

    // MARK: - Compra y restauración

    /// Inicia el flujo nativo de compra de StoreKit 2 para el producto elegido.
    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        guard !isPurchasing else { return false }
        isPurchasing = true
        errorMessage = nil
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await refreshEntitlements()
                return isPro

            case .userCancelled:
                return false

            case .pending:
                errorMessage = "Tu compra está pendiente de aprobación. Se activará automáticamente al confirmarse."
                return false

            @unknown default:
                return false
            }
        } catch StoreError.failedVerification {
            errorMessage = "No se pudo verificar la compra con el App Store."
            return false
        } catch {
            errorMessage = "No se pudo completar la compra: \(error.localizedDescription)"
            return false
        }
    }

    /// Sincroniza con el App Store para restaurar suscripciones o compras previas.
    @discardableResult
    func restorePurchases() async -> Bool {
        guard !isRestoring else { return isPro }
        isRestoring = true
        errorMessage = nil
        defer { isRestoring = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isPro {
                errorMessage = "No encontramos compras activas asociadas a tu cuenta de Apple."
            }
            return isPro
        } catch {
            errorMessage = "No se pudieron restaurar las compras: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: - Verificación de derechos activos (`currentEntitlements`)

    func refreshEntitlements() async {
        var activeIDs: Set<String> = []
        let validIDs = Set(ItineraProductID.allCases.map(\.rawValue))

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard validIDs.contains(transaction.productID) else { continue }
            guard transaction.revocationDate == nil else { continue }

            if let expirationDate = transaction.expirationDate, expirationDate < Date.now {
                continue
            }

            activeIDs.insert(transaction.productID)
        }

        purchasedProductIDs = activeIDs
    }

    // MARK: - Escucha continua de actualizaciones de transacciones

    private func listenForTransactions() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { break }
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }
}

private enum StoreError: Error {
    case failedVerification
}
