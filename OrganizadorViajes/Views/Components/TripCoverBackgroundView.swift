//
//  TripCoverBackgroundView.swift
//  OrganizadorViajes
//

import SwiftUI
import UIKit

/// Caché en memoria (`NSCache`) para evitar volver a descargar la misma foto de portada al hacer scroll.
@MainActor
final class CoverImageCache {
    static let shared = CoverImageCache()

    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 40
    }

    func image(forKey key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func insert(_ image: UIImage, forKey key: String) {
        cache.setObject(image, forKey: key as NSString)
    }
}

/// Fondo reutilizable para tarjetas y cabeceras de viaje.
/// Muestra la foto del destino (con capa oscura para mantener legible el texto) y usa el degradado temático como respaldo.
struct TripCoverBackgroundView: View {
    let imageURLString: String?
    let fallbackGradient: LinearGradient

    @State private var loadedImage: UIImage?

    private let imageService = DestinationImageService()

    var body: some View {
        ZStack {
            // Respaldo siempre presente mientras carga la foto o si no hay internet
            fallbackGradient

            if let loadedImage {
                Image(uiImage: loadedImage)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity.animation(.easeInOut(duration: 0.35)))

                // Capa degradada ("scrim") estilo Apple para garantizar alto contraste del texto blanco
                LinearGradient(
                    colors: [
                        .black.opacity(0.28),
                        .black.opacity(0.18),
                        .black.opacity(0.68)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .clipped()
        .task(id: imageURLString) {
            await loadImageIfNeeded()
        }
    }

    private func loadImageIfNeeded() async {
        guard let urlString = imageURLString, !urlString.isEmpty else {
            loadedImage = nil
            return
        }

        // Si ya está en caché en memoria, la mostramos al instante
        if let cached = CoverImageCache.shared.image(forKey: urlString) {
            loadedImage = cached
            return
        }

        // Si no está en caché, la descargamos de forma asíncrona con cabecera User-Agent válida
        guard let data = await imageService.fetchImageData(from: urlString),
              let uiImage = UIImage(data: data) else {
            loadedImage = nil
            return
        }

        CoverImageCache.shared.insert(uiImage, forKey: urlString)
        withAnimation(.easeInOut(duration: 0.35)) {
            loadedImage = uiImage
        }
    }
}
