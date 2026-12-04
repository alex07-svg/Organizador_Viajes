//
//  ContentView.swift
//  OrganizadorViajes
//
//  Created by Iván Alejandro on 30-11-26.
//

import SwiftData
import SwiftUI

/// Vista raíz que presenta la bienvenida en la primera apertura y luego la navegación principal.
struct ContentView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @State private var shouldPresentNewTripAfterOnboarding = false

    var body: some View {
        Group {
            if hasSeenOnboarding {
                MainTabView(shouldPresentNewTrip: $shouldPresentNewTripAfterOnboarding)
                    .transition(.opacity)
            } else {
                WelcomeView(
                    onExplore: {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            hasSeenOnboarding = true
                        }
                    },
                    onCreateTrip: {
                        shouldPresentNewTripAfterOnboarding = true
                        withAnimation(.easeInOut(duration: 0.35)) {
                            hasSeenOnboarding = true
                        }
                    }
                )
                .transition(.opacity)
            }
        }
    }
}

#Preview {
    ContentView()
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
