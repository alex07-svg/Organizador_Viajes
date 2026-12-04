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

    init() {
        do {
            modelContainer = try ModelContainer(
                for: Trip.self,
                Flight.self,
                Hotel.self,
                ItineraryItem.self,
                FavoritePlace.self,
                Expense.self
            )
            // Precarga automáticamente el viaje de ejemplo solo la primera vez que se abre la app.
            SampleDataSeeder.seedIfNeeded(in: modelContainer.mainContext)
        } catch {
            fatalError("No se pudo inicializar el contenedor de SwiftData: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
