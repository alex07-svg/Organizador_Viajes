//
//  SampleDataSeeder.swift
//  OrganizadorViajes
//

import Foundation
import SwiftData

/// Encargado de precargar un viaje completo de ejemplo la primera vez que el usuario abre la app.
/// Esto permite explorar de inmediato todas las funciones (vuelos, hotel, itinerario, mapa y presupuesto).
@MainActor
enum SampleDataSeeder {
    private static let hasSeededKey = "hasSeededInitialSampleTrip_v1"

    /// Inserta el viaje de ejemplo únicamente si es la primera apertura de la app y aún no existen viajes guardados.
    static func seedIfNeeded(in modelContext: ModelContext, userDefaults: UserDefaults = .standard) {
        guard !userDefaults.bool(forKey: hasSeededKey) else { return }

        // Guardamos la bandera desde el inicio para que, si el usuario decide borrar el viaje de ejemplo,
        // la aplicación respete su decisión y no vuelva a crearlo al reiniciar.
        userDefaults.set(true, forKey: hasSeededKey)

        let descriptor = FetchDescriptor<Trip>()
        let existingTripCount = (try? modelContext.fetchCount(descriptor)) ?? 0
        guard existingTripCount == 0 else { return }

        insertSampleTrip(into: modelContext)
    }

    /// Crea e inserta un viaje de ejemplo a Ciudad de México con reservas, itinerario, favoritos y gastos.
    static func insertSampleTrip(into modelContext: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        let startDate = calendar.date(byAdding: .day, value: 14, to: today) ?? today
        let endDate = calendar.date(byAdding: .day, value: 18, to: today) ?? startDate

        // 1. Viaje principal (la foto de portada de Ciudad de México se descargará automáticamente con Unsplash)
        let sampleTrip = Trip(
            title: "Escapada a Ciudad de México",
            destination: "Ciudad de México, México",
            startDate: startDate,
            endDate: endDate,
            budgetLimit: 1850,
            currency: .usd,
            notes: """
            Viaje de ejemplo precargado para explorar OrganizadorViajes. Puedes editarlo o eliminarlo cuando quieras.

            • Llevar calzado cómodo para recorrer el Centro Histórico y Coyoacán.
            • Reservar boletos del Museo Frida Kahlo con anticipación.
            """,
            symbolName: "building.2.fill",
            themeColor: .indigo,
            latitude: 19.4326,
            longitude: -99.1332
        )
        modelContext.insert(sampleTrip)

        // Helper para construir fechas con hora exacta dentro del viaje (día 0 = Día 1 del viaje)
        func tripDate(dayOffset: Int, hour: Int, minute: Int = 0) -> Date {
            let day = calendar.date(byAdding: .day, value: dayOffset, to: startDate) ?? startDate
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }

        // 2. Vuelos (ida y vuelta)
        let outboundFlight = Flight(
            airline: "Aeroméxico",
            flightNumber: "AM011",
            departureAirport: "SCL",
            arrivalAirport: "MEX",
            departureDate: tripDate(dayOffset: 0, hour: 7, minute: 30),
            arrivalDate: tripDate(dayOffset: 0, hour: 14, minute: 15),
            confirmationCode: "MX84KP",
            seatNumber: "12A",
            cost: 420,
            notes: "Equipaje de mano incluido. Llegada a Terminal 2.",
            trip: sampleTrip
        )

        let returnFlight = Flight(
            airline: "Aeroméxico",
            flightNumber: "AM012",
            departureAirport: "MEX",
            arrivalAirport: "SCL",
            departureDate: tripDate(dayOffset: 4, hour: 21, minute: 40),
            arrivalDate: tripDate(dayOffset: 5, hour: 6, minute: 10),
            confirmationCode: "MX84KP",
            seatNumber: "14F",
            cost: 400,
            notes: "Hacer check-in en línea 24 horas antes del vuelo.",
            trip: sampleTrip
        )

        for flight in [outboundFlight, returnFlight] {
            modelContext.insert(flight)
            sampleTrip.addFlight(flight)
        }

        // 3. Reserva de hotel
        let hotel = Hotel(
            name: "Hotel Boutique Roma Norte",
            address: "Calle Orizaba 115, Roma Norte, Ciudad de México",
            checkInDate: startDate,
            checkOutDate: endDate,
            confirmationCode: "CDMX-5092",
            cost: 480,
            notes: "Desayuno buffet incluido. Check-in a partir de las 15:00 h.",
            latitude: 19.4177,
            longitude: -99.1614,
            trip: sampleTrip
        )
        modelContext.insert(hotel)
        sampleTrip.addHotel(hotel)

        // 4. Itinerario por días con horarios
        let itineraryItems = [
            // Día 1
            ItineraryItem(
                title: "Check-in y paseo por Roma Norte",
                date: tripDate(dayOffset: 0, hour: 16, minute: 0),
                locationName: "Parque México y Plaza Río de Janeiro",
                category: .sightseeing,
                notes: "Caminata tranquila para conocer cafés y librerías del barrio.",
                isCompleted: true,
                trip: sampleTrip
            ),
            ItineraryItem(
                title: "Cena de bienvenida con tacos al pastor",
                date: tripDate(dayOffset: 0, hour: 20, minute: 0),
                locationName: "Roma Norte, CDMX",
                category: .food,
                notes: "Probar tacos de trompo, quesadillas y agua de jamaica.",
                trip: sampleTrip
            ),
            // Día 2
            ItineraryItem(
                title: "Palacio de Bellas Artes y Centro Histórico",
                date: tripDate(dayOffset: 1, hour: 9, minute: 30),
                locationName: "Av. Juárez s/n, Centro Histórico",
                category: .sightseeing,
                notes: "Subir al mirador de la Torre Latinoamericana al terminar.",
                trip: sampleTrip
            ),
            ItineraryItem(
                title: "Almuerzo en terraza frente al Zócalo",
                date: tripDate(dayOffset: 1, hour: 13, minute: 30),
                locationName: "Plaza de la Constitución",
                category: .food,
                notes: "Recomendado reservar mesa con vista a la Catedral.",
                trip: sampleTrip
            ),
            ItineraryItem(
                title: "Visita al Castillo de Chapultepec",
                date: tripDate(dayOffset: 1, hour: 16, minute: 30),
                locationName: "Bosque de Chapultepec I Sección",
                category: .activity,
                notes: "Excelente vista de Paseo de la Reforma al atardecer.",
                trip: sampleTrip
            ),
            // Día 3
            ItineraryItem(
                title: "Excursión a las Pirámides de Teotihuacán",
                date: tripDate(dayOffset: 2, hour: 8, minute: 0),
                locationName: "Zona Arqueológica de Teotihuacán",
                category: .activity,
                notes: "Llevar gorra, protector solar y botella de agua.",
                trip: sampleTrip
            ),
            ItineraryItem(
                title: "Tarde de café y tiendas en Condesa",
                date: tripDate(dayOffset: 2, hour: 18, minute: 30),
                locationName: "Avenida Álvaro Obregón",
                category: .shopping,
                trip: sampleTrip
            ),
            // Día 4
            ItineraryItem(
                title: "Museo Frida Kahlo (Casa Azul)",
                date: tripDate(dayOffset: 3, hour: 10, minute: 30),
                locationName: "Londres 247, Coyoacán",
                category: .sightseeing,
                notes: "Presentar boletos con código QR 15 minutos antes.",
                trip: sampleTrip
            ),
            ItineraryItem(
                title: "Mercado de Coyoacán y churros",
                date: tripDate(dayOffset: 3, hour: 14, minute: 0),
                locationName: "Jardín Centenario, Coyoacán",
                category: .food,
                trip: sampleTrip
            ),
            // Día 5
            ItineraryItem(
                title: "Compras de artesanías en La Ciudadela",
                date: tripDate(dayOffset: 4, hour: 11, minute: 0),
                locationName: "Mercado de Artesanías La Ciudadela",
                category: .shopping,
                trip: sampleTrip
            ),
            ItineraryItem(
                title: "Traslado al Aeropuerto Internacional (AICM)",
                date: tripDate(dayOffset: 4, hour: 18, minute: 30),
                locationName: "Terminal 2, AICM",
                category: .transport,
                notes: "Salir con 3 horas de anticipación por el tráfico de la tarde.",
                trip: sampleTrip
            )
        ]

        for item in itineraryItems {
            modelContext.insert(item)
            sampleTrip.addItineraryItem(item)
        }

        // 5. Lugares favoritos con coordenadas reales para la pestaña Mapa
        let favoritePlaces = [
            FavoritePlace(
                name: "Palacio de Bellas Artes",
                address: "Av. Juárez s/n, Centro Histórico, Ciudad de México",
                category: .landmark,
                latitude: 19.4352,
                longitude: -99.1412,
                notes: "Imperdible para fotografías desde la terraza de enfrente.",
                trip: sampleTrip
            ),
            FavoritePlace(
                name: "Museo Frida Kahlo (Casa Azul)",
                address: "Londres 247, Del Carmen, Coyoacán, Ciudad de México",
                category: .museum,
                latitude: 19.3552,
                longitude: -99.1625,
                notes: "Comprar boletos en línea con varios días de anticipación.",
                trip: sampleTrip
            ),
            FavoritePlace(
                name: "Castillo de Chapultepec",
                address: "Bosque de Chapultepec I Sección, Ciudad de México",
                category: .nature,
                latitude: 19.4204,
                longitude: -99.1819,
                notes: "Rodeado por uno de los parques urbanos más grandes del mundo.",
                trip: sampleTrip
            ),
            FavoritePlace(
                name: "Café Nin",
                address: "Havre 73, Juárez, Ciudad de México",
                category: .cafe,
                latitude: 19.4270,
                longitude: -99.1566,
                notes: "Muy conocido por su pan dulce artesanal y café de especialidad.",
                trip: sampleTrip
            )
        ]

        for place in favoritePlaces {
            modelContext.insert(place)
            sampleTrip.addFavoritePlace(place)
        }

        // 6. Gastos adicionales para visualizar el gráfico de presupuesto
        let expenses = [
            Expense(
                title: "Entradas Museo Frida Kahlo",
                amount: 35,
                date: tripDate(dayOffset: 3, hour: 10),
                category: .activities,
                notes: "Reserva anticipada en línea.",
                trip: sampleTrip
            ),
            Expense(
                title: "Tour guiado a Teotihuacán",
                amount: 75,
                date: tripDate(dayOffset: 2, hour: 8),
                category: .activities,
                notes: "Incluye transporte ida y vuelta.",
                trip: sampleTrip
            ),
            Expense(
                title: "Tarjeta de Movilidad y traslados",
                amount: 45,
                date: tripDate(dayOffset: 0, hour: 15),
                category: .transport,
                trip: sampleTrip
            ),
            Expense(
                title: "Presupuesto inicial de gastronomía",
                amount: 120,
                date: tripDate(dayOffset: 1, hour: 13),
                category: .food,
                notes: "Tacos, mercados y cafés locales.",
                trip: sampleTrip
            ),
            Expense(
                title: "Seguro de asistencia al viajero",
                amount: 55,
                date: today,
                category: .health,
                notes: "Cobertura médica internacional por 5 días.",
                trip: sampleTrip
            )
        ]

        for expense in expenses {
            modelContext.insert(expense)
            sampleTrip.addExpense(expense)
        }

        // 7. Lista de equipaje inicial de ejemplo
        let packingItems: [PackingItem] = [
            PackingItem(
                name: "Pasaporte vigente",
                quantity: 1,
                category: .documents,
                isPacked: true,
                notes: "Llevar en bolso de mano.",
                trip: sampleTrip
            ),
            PackingItem(
                name: "Cargador USB-C y batería portátil",
                quantity: 1,
                category: .electronics,
                isPacked: true,
                trip: sampleTrip
            ),
            PackingItem(
                name: "Calzado cómodo para caminar",
                quantity: 1,
                category: .clothing,
                isPacked: false,
                notes: "Ideal para Chapultepec y Coyoacán.",
                trip: sampleTrip
            ),
            PackingItem(
                name: "Chaqueta ligera para la noche",
                quantity: 1,
                category: .clothing,
                isPacked: false,
                trip: sampleTrip
            ),
            PackingItem(
                name: "Protector solar y lentes de sol",
                quantity: 1,
                category: .accessories,
                isPacked: false,
                trip: sampleTrip
            )
        ]

        for item in packingItems {
            modelContext.insert(item)
            sampleTrip.addPackingItem(item)
        }

        try? modelContext.save()
    }
}
