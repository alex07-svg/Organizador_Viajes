//
//  TripStyleHelpers.swift
//  OrganizadorViajes
//

import SwiftUI

/// Extensión de `TripThemeColor` dedicada a la capa visual (SwiftUI).
/// Separar esto del archivo `Models/Trip.swift` mantiene los modelos puros e independientes de la interfaz.
extension TripThemeColor {
    /// Color principal de acento para íconos, insignias y barras de progreso.
    var color: Color {
        switch self {
        case .blue: .blue
        case .indigo: .indigo
        case .teal: .teal
        case .orange: .orange
        case .pink: .pink
        case .green: .green
        }
    }

    /// Degradado suave estilo Apple para los encabezados y tarjetas de viaje.
    var gradient: LinearGradient {
        let colors: [Color] = switch self {
        case .blue: [Color.blue, Color.cyan]
        case .indigo: [Color.indigo, Color.purple]
        case .teal: [Color.teal, Color.mint]
        case .orange: [Color.orange, Color.red.opacity(0.85)]
        case .pink: [Color.pink, Color.purple.opacity(0.85)]
        case .green: [Color.green, Color.teal]
        }

        return LinearGradient(
            colors: colors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

/// Extensión visual y de formato sobre `Trip` para reutilizar en tarjetas y pantallas de detalle.
extension Trip {
    /// Rango de fechas legible, por ejemplo: "12 ene – 19 ene 2027".
    var formattedDateRange: String {
        let startText = startDate.formatted(.dateTime.day().month(.abbreviated))
        let endText = endDate.formatted(.dateTime.day().month(.abbreviated).year())
        return "\(startText) – \(endText)"
    }

    /// Etiqueta del estado temporal del viaje respecto al día de hoy.
    var statusBadgeText: String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: endDate)

        if today < start {
            let daysLeft = calendar.dateComponents([.day], from: today, to: start).day ?? 0
            if daysLeft == 1 {
                return "Mañana"
            }
            return "En \(daysLeft) días"
        } else if today <= end {
            return "En curso"
        } else {
            return "Finalizado"
        }
    }

    /// Indica si el viaje ya terminó.
    var isPast: Bool {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let end = calendar.startOfDay(for: endDate)
        return today > end
    }

    /// Formatea un monto numérico usando la divisa configurada del viaje.
    func formattedAmount(_ amount: Double) -> String {
        amount.formatted(.currency(code: currency.rawValue).precision(.fractionLength(0...2)))
    }
}

/// Catálogo de íconos SF Symbols sugeridos al crear o editar un viaje.
enum TripSymbolCatalog {
    static let options: [(symbol: String, label: String)] = [
        ("airplane", "Avión"),
        ("beach.umbrella.fill", "Playa"),
        ("mountain.2.fill", "Montaña"),
        ("building.2.fill", "Ciudad"),
        ("car.fill", "Carretera"),
        ("ferry.fill", "Crucero"),
        ("tent.fill", "Camping"),
        ("suitcase.rolling.fill", "Escapada")
    ]
}

/// Helpers de compatibilidad para usar Liquid Glass en iOS 26+ y estilos equivalentes en iOS 18.
extension View {
    @ViewBuilder
    func adaptiveGlassButtonStyle() -> some View {
        if #available(iOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    func adaptiveGlassProminentButtonStyle() -> some View {
        if #available(iOS 26.0, *) {
            self.buttonStyle(.glassProminent)
        } else {
            self.buttonStyle(.borderedProminent)
        }
    }

    @ViewBuilder
    func adaptiveGlassSurface<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            self.background(.ultraThinMaterial, in: shape)
        }
    }
}
