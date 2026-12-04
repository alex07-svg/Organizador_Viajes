//
//  AppLegalConfig.swift
//  OrganizadorViajes
//

import Foundation

/// Enlaces legales, metadatos de versión y atribuciones externas requeridas por App Store Review.
enum AppLegalConfig {
    /// Términos de uso estándar de Apple (EULA), aceptado oficialmente para suscripciones StoreKit.
    static let termsOfUseURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")

    /// URL pública de la Política de Privacidad (lista para alojar con GitHub Pages desde `docs/privacy.html`).
    static let privacyPolicyURL = URL(string: "https://alex07-svg.github.io/Organizador_Viajes/privacy.html")

    /// Enlaces de atribución de servicios externos.
    static let unsplashURL = URL(string: "https://unsplash.com/?utm_source=itinera&utm_medium=referral")
    static let openMeteoURL = URL(string: "https://open-meteo.com/")
    static let exchangeRateAPIURL = URL(string: "https://www.exchangerate-api.com/")

    /// Versión comercial y número de compilación leídos desde el bundle de la app (ej. "1.0 (1)").
    static var formattedAppVersion: String {
        let shortVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(shortVersion) (\(buildNumber))"
    }
}
