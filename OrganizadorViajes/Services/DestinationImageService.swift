//
//  DestinationImageService.swift
//  OrganizadorViajes
//

import Foundation

/// Servicio que obtiene automáticamente una foto emblemática en formato horizontal para un destino
/// usando la API oficial de Unsplash (`https://api.unsplash.com/search/photos`).
struct DestinationImageService: Sendable {
    private let session: URLSession

    private static let placeholderKey = "PEGA_AQUI_TU_UNSPLASH_ACCESS_KEY"

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Lee la Access Key de Unsplash desde el archivo `Secrets.plist` incluido en el bundle de la app.
    /// Guardar llaves en un archivo separado (y no dentro del código Swift) es una buena práctica de seguridad.
    private static func loadUnsplashAccessKey() -> String? {
        guard let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let rawKey = plist["UNSPLASH_ACCESS_KEY"] as? String else {
            return nil
        }

        let trimmedKey = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty, trimmedKey != placeholderKey else {
            return nil
        }

        return trimmedKey
    }

    /// Busca una URL de foto emblemática en Unsplash para el destino dado (ej. "Ciudad de México" o "Tokio, Japón").
    /// Si se pasa `excluding`, intentará devolver una foto distinta a la actual (ideal para "Actualizar foto de portada").
    func fetchCoverImageURL(for destination: String, excluding currentURL: String? = nil) async -> String? {
        guard let accessKey = Self.loadUnsplashAccessKey() else {
            print("⚠️ [DestinationImageService] Configura tu UNSPLASH_ACCESS_KEY en Secrets.plist para descargar portadas.")
            return nil
        }

        let candidateQueries = buildCandidateQueries(from: destination)
        guard !candidateQueries.isEmpty else { return nil }

        for query in candidateQueries {
            let photoURLs = await searchUnsplashPhotos(query: query, accessKey: accessKey)
            guard !photoURLs.isEmpty else { continue }

            // Si el usuario pidió cambiar la foto, elegimos una distinta entre los resultados top.
            if let currentURL {
                let alternatives = photoURLs.filter { $0 != currentURL }
                if let nextPhoto = alternatives.randomElement() {
                    return nextPhoto
                }
            }

            return photoURLs.first
        }

        return nil
    }

    /// Descarga los bytes de la imagen desde la URL devuelta por Unsplash.
    func fetchImageData(from urlString: String) async -> Data? {
        guard let url = URL(string: urlString) else { return nil }

        do {
            let (data, response) = try await session.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                return nil
            }
            return data
        } catch {
            return nil
        }
    }

    // MARK: - Helpers privados

    /// Construye consultas ordenadas desde la más emblemática a la más general.
    /// Ejemplo para "Ciudad de México, México":
    /// 1. "Ciudad de México landmark"
    /// 2. "Ciudad de México"
    /// 3. "Ciudad de México, México"
    private func buildCandidateQueries(from destination: String) -> [String] {
        let full = destination.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !full.isEmpty else { return [] }

        let primaryCity = full
            .split(separator: ",")
            .first
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) } ?? full

        var queries: [String] = []

        if !primaryCity.isEmpty {
            queries.append("\(primaryCity) landmark")
            queries.append(primaryCity)
        }

        if !queries.contains(full) {
            queries.append(full)
        }

        return queries
    }

    private func searchUnsplashPhotos(query: String, accessKey: String) async -> [String] {
        var components = URLComponents(string: "https://api.unsplash.com/search/photos")
        components?.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "orientation", value: "landscape"),
            URLQueryItem(name: "content_filter", value: "high"),
            URLQueryItem(name: "per_page", value: "8"),
            URLQueryItem(name: "order_by", value: "relevant")
        ]

        guard let url = components?.url else { return [] }

        // Unsplash autentica mediante la cabecera HTTP `Authorization: Client-ID <AccessKey>`.
        var request = URLRequest(url: url)
        request.setValue("Client-ID \(accessKey)", forHTTPHeaderField: "Authorization")
        request.setValue("v1", forHTTPHeaderField: "Accept-Version")

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else { return [] }

            guard (200...299).contains(httpResponse.statusCode) else {
                print("⚠️ [DestinationImageService] Unsplash respondió con código HTTP \(httpResponse.statusCode).")
                return []
            }

            let decoded = try JSONDecoder().decode(UnsplashSearchResponse.self, from: data)
            return decoded.results.map(\.urls.regular)
        } catch {
            print("⚠️ [DestinationImageService] Error al consultar Unsplash: \(error.localizedDescription)")
            return []
        }
    }
}

// MARK: - Estructuras Decodable para el JSON de Unsplash

private struct UnsplashSearchResponse: Decodable {
    let results: [UnsplashPhoto]
}

private struct UnsplashPhoto: Decodable {
    let id: String
    let urls: UnsplashPhotoURLs
}

private struct UnsplashPhotoURLs: Decodable {
    let regular: String
}
