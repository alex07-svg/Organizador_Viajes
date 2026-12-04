//
//  WeatherService.swift
//  OrganizadorViajes
//

import Foundation

/// Errores posibles al consultar la API de clima.
enum WeatherServiceError: LocalizedError {
    case invalidQuery
    case destinationNotFound
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidQuery:
            "Escribe un nombre de ciudad válido para consultar el clima."
        case .destinationNotFound:
            "No encontramos el clima para este destino. Prueba escribiendo solo la ciudad (ej. Madrid o Tokio)."
        case .invalidResponse:
            "No se pudo obtener el clima en este momento. Verifica tu conexión a internet."
        }
    }
}

/// Información resumida y lista para mostrar en la interfaz de clima del destino.
struct DestinationWeather: Sendable {
    let locationName: String
    let temperatureCelsius: Double
    let windSpeedKmh: Double
    let maxTemperatureCelsius: Double?
    let minTemperatureCelsius: Double?
    let weatherCode: Int
    let isDay: Bool

    /// Descripción amigable en español a partir del código estándar WMO de Open-Meteo.
    var conditionDescription: String {
        switch weatherCode {
        case 0: "Despejado"
        case 1, 2: "Parcialmente nublado"
        case 3: "Nublado"
        case 45, 48: "Niebla"
        case 51, 53, 55, 56, 57: "Llovizna"
        case 61, 63, 65, 66, 67: "Lluvia"
        case 71, 73, 75, 77: "Nieve"
        case 80, 81, 82: "Chubascos"
        case 85, 86: "Chubascos de nieve"
        case 95, 96, 99: "Tormenta eléctrica"
        default: "Clima variable"
        }
    }

    /// Ícono oficial SF Symbol correspondiente al clima actual.
    var symbolName: String {
        switch weatherCode {
        case 0: isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51, 53, 55, 56, 57: "cloud.drizzle.fill"
        case 61, 63, 65, 66, 67, 80, 81, 82: "cloud.rain.fill"
        case 71, 73, 75, 77, 85, 86: "cloud.snow.fill"
        case 95, 96, 99: "cloud.bolt.rain.fill"
        default: "cloud.sun.fill"
        }
    }
}

/// Servicio que consume las APIs públicas y gratuitas de Open-Meteo usando `URLSession` y `async/await`.
struct WeatherService: Sendable {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Obtiene el clima actual para el nombre de una ciudad o destino (ej. "Madrid, España").
    func fetchWeather(for destination: String) async throws -> DestinationWeather {
        // Si el usuario escribió "Madrid, España", tomamos la primera parte ("Madrid") para mejorar la coincidencia.
        let primaryCity = destination
            .split(separator: ",")
            .first
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) } ?? destination.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !primaryCity.isEmpty else {
            throw WeatherServiceError.invalidQuery
        }

        // Paso 1: Convertir el nombre de la ciudad en latitud y longitud (Geocoding API).
        let geoLocation = try await geocodeCity(named: primaryCity)

        // Paso 2: Consultar el pronóstico actual en esas coordenadas (Forecast API).
        return try await fetchForecast(for: geoLocation)
    }

    // MARK: - Peticiones HTTP privadas

    private func geocodeCity(named city: String) async throws -> GeocodingResult {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: city),
            URLQueryItem(name: "count", value: "1"),
            URLQueryItem(name: "language", value: "es"),
            URLQueryItem(name: "format", value: "json")
        ]

        guard let url = components?.url else {
            throw WeatherServiceError.invalidQuery
        }

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw WeatherServiceError.invalidResponse
        }

        let decoded = try JSONDecoder().decode(GeocodingResponse.self, from: data)
        guard let firstMatch = decoded.results?.first else {
            throw WeatherServiceError.destinationNotFound
        }

        return firstMatch
    }

    private func fetchForecast(for location: GeocodingResult) async throws -> DestinationWeather {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(location.latitude)),
            URLQueryItem(name: "longitude", value: String(location.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code,wind_speed_10m,is_day"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "1")
        ]

        guard let url = components?.url else {
            throw WeatherServiceError.invalidResponse
        }

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw WeatherServiceError.invalidResponse
        }

        let decoded = try JSONDecoder().decode(ForecastResponse.self, from: data)
        let displayLocation = [location.name, location.country].compactMap { $0 }.joined(separator: ", ")

        return DestinationWeather(
            locationName: displayLocation,
            temperatureCelsius: decoded.current.temperature2m,
            windSpeedKmh: decoded.current.windSpeed10m,
            maxTemperatureCelsius: decoded.daily?.temperature2mMax.first,
            minTemperatureCelsius: decoded.daily?.temperature2mMin.first,
            weatherCode: decoded.current.weatherCode,
            isDay: decoded.current.isDay == 1
        )
    }
}

// MARK: - Estructuras Decodable para parsear el JSON de Open-Meteo

private struct GeocodingResponse: Decodable {
    let results: [GeocodingResult]?
}

private struct GeocodingResult: Decodable {
    let name: String
    let country: String?
    let latitude: Double
    let longitude: Double
}

private struct ForecastResponse: Decodable {
    let current: CurrentWeatherPayload
    let daily: DailyWeatherPayload?
}

private struct CurrentWeatherPayload: Decodable {
    let temperature2m: Double
    let weatherCode: Int
    let windSpeed10m: Double
    let isDay: Int

    enum CodingKeys: String, CodingKey {
        case temperature2m = "temperature_2m"
        case weatherCode = "weather_code"
        case windSpeed10m = "wind_speed_10m"
        case isDay = "is_day"
    }
}

private struct DailyWeatherPayload: Decodable {
    let temperature2mMax: [Double]
    let temperature2mMin: [Double]

    enum CodingKeys: String, CodingKey {
        case temperature2mMax = "temperature_2m_max"
        case temperature2mMin = "temperature_2m_min"
    }
}
