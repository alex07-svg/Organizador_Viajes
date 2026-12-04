//
//  DestinationWeatherCard.swift
//  OrganizadorViajes
//

import SwiftUI

/// Tarjeta estilo Apple Weather que consulta el clima actual del destino usando `WeatherService`.
struct DestinationWeatherCard: View {
    let destination: String
    let accentColor: Color

    @State private var weather: DestinationWeather?
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let weatherService = WeatherService()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Clima en destino", systemImage: "cloud.sun.fill")
                    .font(.headline)

                Spacer()

                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button {
                        Task { await loadWeather() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Actualizar clima")
                }
            }

            if let weather {
                weatherContent(weather)
            } else if let errorMessage {
                HStack(spacing: 10) {
                    Image(systemName: "wifi.exclamationmark")
                        .foregroundStyle(.orange)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Consultando el clima actual para \(destination)...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        // `.task(id:)` ejecuta la llamada asíncrona al aparecer la vista y la repite si cambia el destino.
        .task(id: destination) {
            await loadWeather()
        }
    }

    private func weatherContent(_ weather: DestinationWeather) -> some View {
        HStack(spacing: 16) {
            Image(systemName: weather.symbolName)
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 38))
                .frame(width: 52, height: 52)
                .background(accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(weather.locationName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                Text(weather.conditionDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    if let minTemp = weather.minTemperatureCelsius, let maxTemp = weather.maxTemperatureCelsius {
                        Text("Mín \(Int(minTemp.rounded()))° · Máx \(Int(maxTemp.rounded()))°")
                    }
                    Label("\(Int(weather.windSpeedKmh.rounded())) km/h", systemImage: "wind")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(Int(weather.temperatureCelsius.rounded()))°")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(accentColor)
        }
    }

    private func loadWeather() async {
        isLoading = true
        errorMessage = nil

        do {
            weather = try await weatherService.fetchWeather(for: destination)
        } catch {
            weather = nil
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}

#Preview {
    DestinationWeatherCard(destination: "Madrid, España", accentColor: .indigo)
        .padding()
        .background(Color(.systemGroupedBackground))
}
