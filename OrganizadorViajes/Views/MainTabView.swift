//
//  MainTabView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Contenedor raíz de pestañas de la aplicación usando la sintaxis moderna `Tab` de SwiftUI.
struct MainTabView: View {
    /// Permite abrir automáticamente el formulario de nuevo viaje al salir de la pantalla de bienvenida.
    @Binding var shouldPresentNewTrip: Bool

    init(shouldPresentNewTrip: Binding<Bool> = .constant(false)) {
        _shouldPresentNewTrip = shouldPresentNewTrip
    }

    var body: some View {
        TabView {
            Tab("Viajes", systemImage: "airplane") {
                TripsListView(shouldPresentNewTrip: $shouldPresentNewTrip)
            }

            Tab("Mapa", systemImage: "map") {
                ExploreMapView()
            }

            Tab("Presupuesto", systemImage: "chart.pie.fill") {
                BudgetDashboardView()
            }

            Tab("Ajustes", systemImage: "gearshape.fill") {
                SettingsView()
            }
        }
    }
}

#Preview {
    MainTabView()
        .environment(StoreManager())
        .modelContainer(for: [
            Trip.self,
            Flight.self,
            Hotel.self,
            ItineraryItem.self,
            FavoritePlace.self,
            Expense.self,
            PackingItem.self
        ], inMemory: true)
}
