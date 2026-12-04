//
//  ContentView.swift
//  OrganizadorViajes
//
//  Created by Iván Alejandro on 30-11-26.
//

import SwiftData
import SwiftUI

/// Vista raíz que muestra la navegación principal por pestañas de la aplicación.
struct ContentView: View {
    var body: some View {
        MainTabView()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [
            Trip.self,
            Flight.self,
            Hotel.self,
            ItineraryItem.self,
            FavoritePlace.self,
            Expense.self
        ], inMemory: true)
}
