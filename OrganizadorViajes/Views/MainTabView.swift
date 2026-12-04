//
//  MainTabView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Contenedor raíz de pestañas de la aplicación usando la sintaxis moderna `Tab` de SwiftUI.
struct MainTabView: View {
    var body: some View {
        TabView {
            Tab("Viajes", systemImage: "airplane") {
                TripsListView()
            }

            Tab("Mapa", systemImage: "map") {
                ExploreMapView()
            }

            Tab("Presupuesto", systemImage: "chart.pie.fill") {
                BudgetDashboardView()
            }
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: [
            Trip.self,
            Flight.self,
            Hotel.self,
            ItineraryItem.self,
            FavoritePlace.self,
            Expense.self
        ], inMemory: true)
}
