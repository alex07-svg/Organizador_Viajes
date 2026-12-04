//
//  OrganizadorViajesApp.swift
//  OrganizadorViajes
//
//  Created by Iván Alejandro on 30-11-26.
//

import SwiftData
import SwiftUI

@main
struct OrganizadorViajesApp: App {
    /// Contenedor principal de SwiftData compartido con toda la jerarquía de vistas.
    private let modelContainer: ModelContainer

    /// Gestor de compras y suscripciones de StoreKit 2 compartido por toda la app.
    @State private var storeManager = StoreManager()

    init() {
        do {
            let schema = Schema([
                Trip.self,
                Flight.self,
                Hotel.self,
                ItineraryItem.self,
                FavoritePlace.self,
                Expense.self,
                PackingItem.self
            ])

            // Por ahora usa almacenamiento local (`.none`).
            // Cuando actives la capability iCloud (CloudKit) en Xcode con cuenta Apple Developer,
            // cambia `.none` por `.automatic` para sincronizar viajes entre dispositivos.
            let configuration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )

            modelContainer = try ModelContainer(
                for: schema,
                configurations: [configuration]
            )
            // Precarga automáticamente el viaje de ejemplo solo la primera vez que se abre la app.
            SampleDataSeeder.seedIfNeeded(in: modelContainer.mainContext)
            // Permite mostrar notificaciones locales como banner incluso con la app en primer plano.
            NotificationService.configureForegroundPresentation()
        } catch {
            fatalError("No se pudo inicializar el contenedor de SwiftData: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(storeManager)
        }
        .modelContainer(modelContainer)
    }
}
