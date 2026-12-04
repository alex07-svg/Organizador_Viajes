//
//  CurrencyService.swift
//  OrganizadorViajes
//

import Foundation

/// Errores posibles al consultar tasas de cambio desde la API.
enum CurrencyServiceError: LocalizedError {
    case invalidURL
    case networkFailure
    case currencyNotAvailable

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "No se pudo construir la dirección del servicio de divisas."
        case .networkFailure:
            "No fue posible descargar las tasas de cambio. Verifica tu conexión a internet."
        case .currencyNotAvailable:
            "La moneda seleccionada no está disponible en este momento."
        }
    }
}

/// Resultado de las tasas de cambio para una moneda base.
struct ExchangeRatesSnapshot: Sendable {
    let baseCurrency: CurrencyCode
    let rates: [String: Double]
    let lastUpdatedText: String

    /// Devuelve la tasa de conversión hacia otra moneda.
    func rate(to target: CurrencyCode) -> Double? {
        if baseCurrency == target { return 1.0 }
        return rates[target.rawValue]
    }
}

/// Servicio que obtiene tasas de cambio reales (incluyendo USD, EUR, CLP, MXN, ARS, COP, GBP, JPY)
/// usando la API pública ExchangeRate-API (`open.er-api.com`) con `URLSession` y `async/await`.
struct CurrencyService: Sendable {
    private let session: URLSession

    nonisolated init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchRates(base: CurrencyCode) async throws -> ExchangeRatesSnapshot {
        guard let url = URL(string: "https://open.er-api.com/v6/latest/\(base.rawValue)") else {
            throw CurrencyServiceError.invalidURL
        }

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw CurrencyServiceError.networkFailure
        }

        let decoded = try JSONDecoder().decode(ExchangeRateAPIResponse.self, from: data)
        guard decoded.result == "success" else {
            throw CurrencyServiceError.networkFailure
        }

        return ExchangeRatesSnapshot(
            baseCurrency: base,
            rates: decoded.rates,
            lastUpdatedText: decoded.timeLastUpdateUtc ?? "Actualizado hoy"
        )
    }
}

// MARK: - Payload JSON Decodable

private struct ExchangeRateAPIResponse: Decodable {
    let result: String
    let baseCode: String
    let timeLastUpdateUtc: String?
    let rates: [String: Double]

    enum CodingKeys: String, CodingKey {
        case result
        case baseCode = "base_code"
        case timeLastUpdateUtc = "time_last_update_utc"
        case rates
    }
}
