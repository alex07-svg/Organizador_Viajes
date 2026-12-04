//
//  LegalDocumentView.swift
//  OrganizadorViajes
//

import SwiftUI

/// Vista nativa con la Política de Privacidad de Itinera, accesible sin conexión
/// tanto desde Ajustes como desde el Paywall de suscripciones.
struct LegalDocumentView: View {
    @Environment(\.dismiss) private var dismiss

    let showCloseButton: Bool

    init(showCloseButton: Bool = false) {
        self.showCloseButton = showCloseButton
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Política de Privacidad")
                        .font(.title2.bold())
                    Text("Itinera · Última actualización: 2026")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                section(
                    title: "1. Tu privacidad es prioridad",
                    body: "Itinera no requiere crear una cuenta, no recopila datos personales con fines publicitarios ni utiliza rastreadores de terceros. Toda la información de tus viajes (destinos, vuelos, hoteles, itinerarios, equipaje, lugares favoritos y gastos) se guarda directamente en tu dispositivo."
                )

                section(
                    title: "2. Almacenamiento y respaldo",
                    body: "Tus viajes se almacenan localmente mediante SwiftData en tu dispositivo. Cuando la sincronización con iCloud esté activa, los datos se sincronizarán exclusivamente a través de tu cuenta privada de iCloud administrada por Apple; el desarrollador no tiene acceso a tus datos personales."
                )

                section(
                    title: "3. Notificaciones locales",
                    body: "Si activas recordatorios de vuelos o actividades, Itinera programa notificaciones locales en tu dispositivo usando el marco UserNotifications de Apple. Estas alertas no envían datos a servidores externos."
                )

                section(
                    title: "4. Servicios externos de consulta",
                    body: "Para mostrar información útil sobre tus destinos, la app realiza consultas puntuales únicamente con los datos estrictamente necesarios:\n• Open-Meteo: nombre de la ciudad del destino para obtener el clima actual.\n• ExchangeRate-API: código de moneda (ej. USD, EUR, CLP) para mostrar tasas de cambio.\n• Unsplash: nombre del destino para mostrar una fotografía de portada.\n• Apple MapKit: búsqueda de lugares y cálculo de rutas."
                )

                section(
                    title: "5. Compras y suscripciones",
                    body: "Las suscripciones y compras de Itinera Pro se procesan de forma segura exclusivamente a través del App Store (StoreKit 2). Itinera nunca tiene acceso a tu tarjeta ni a tus datos bancarios."
                )

                section(
                    title: "6. Control total de tus datos",
                    body: "Puedes editar o eliminar cualquier viaje, vuelo, gasto o actividad en cualquier momento desde la aplicación. Al desinstalar Itinera, todos los datos locales se eliminan del dispositivo."
                )

                if let webURL = AppLegalConfig.privacyPolicyURL {
                    Link(destination: webURL) {
                        Label("Abrir versión web", systemImage: "safari")
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.top, 4)
                }
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Privacidad")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showCloseButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func section(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }
}

#Preview {
    NavigationStack {
        LegalDocumentView()
    }
}
