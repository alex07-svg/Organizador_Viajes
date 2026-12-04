//
//  TripPDFExportSheet.swift
//  OrganizadorViajes
//

import PDFKit
import SwiftData
import SwiftUI

/// Hoja interactiva para elegir qué secciones exportar, previsualizar el PDF en vivo
/// y compartirlo o guardarlo con el botón nativo `ShareLink`.
struct TripPDFExportSheet: View {
    @Environment(\.dismiss) private var dismiss

    let trip: Trip

    @State private var options = TripPDFExportOptions()
    @State private var pdfURL: URL?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                sectionTogglesBar

                Divider()

                previewArea
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Exportar PDF")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") {
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                shareFooter
            }
            .onAppear {
                regeneratePDF()
            }
            .onChange(of: options) { _, _ in
                regeneratePDF()
            }
        }
    }

    // MARK: - Subvistas

    private var sectionTogglesBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                sectionChip(
                    title: "Presupuesto",
                    icon: "creditcard.fill",
                    isOn: $options.includeBudget
                )
                sectionChip(
                    title: "Reservas",
                    icon: "airplane",
                    isOn: $options.includeBookings
                )
                sectionChip(
                    title: "Itinerario",
                    icon: "checklist",
                    isOn: $options.includeItinerary
                )
                sectionChip(
                    title: "Equipaje",
                    icon: "suitcase.fill",
                    isOn: $options.includePacking
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Color(.secondarySystemGroupedBackground))
    }

    private func sectionChip(title: String, icon: String, isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(.snappy) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            Label(title, systemImage: isOn.wrappedValue ? "checkmark.circle.fill" : icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isOn.wrappedValue ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    isOn.wrappedValue ? trip.themeColor.color : Color(.tertiarySystemFill),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var previewArea: some View {
        if let errorMessage {
            ContentUnavailableView {
                Label("No se pudo generar el PDF", systemImage: "exclamationmark.triangle.fill")
            } description: {
                Text(errorMessage)
            }
        } else if !options.hasAnySectionSelected {
            ContentUnavailableView {
                Label("Selecciona al menos una sección", systemImage: "doc.text")
            } description: {
                Text("Activa Presupuesto, Reservas, Itinerario o Equipaje arriba para armar tu documento.")
            }
        } else if let pdfURL {
            PDFDocumentPreview(url: pdfURL)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ProgressView("Generando vista previa...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var shareFooter: some View {
        VStack(spacing: 6) {
            if let pdfURL, options.hasAnySectionSelected {
                ShareLink(
                    item: pdfURL,
                    subject: Text("Guía de viaje: \(trip.title)"),
                    message: Text("Te comparto el itinerario y resumen de \(trip.title) creado en Itinera."),
                    preview: SharePreview(
                        "\(trip.title).pdf",
                        image: Image(systemName: "doc.richtext.fill")
                    )
                ) {
                    Label("Compartir o guardar PDF", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .adaptiveGlassProminentButtonStyle()
                .tint(trip.themeColor.color)
                .controlSize(.large)
            } else {
                Button {} label: {
                    Label("Compartir o guardar PDF", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .adaptiveGlassProminentButtonStyle()
                .controlSize(.large)
                .disabled(true)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    // MARK: - Generación

    private func regeneratePDF() {
        guard options.hasAnySectionSelected else {
            pdfURL = nil
            errorMessage = nil
            return
        }

        do {
            pdfURL = try TripPDFExporter.generatePDF(for: trip, options: options)
            errorMessage = nil
        } catch {
            pdfURL = nil
            errorMessage = "Ocurrió un error al crear el documento: \(error.localizedDescription)"
        }
    }
}

/// Envoltorio liviano de `PDFView` (PDFKit) para mostrar la vista previa real del documento en SwiftUI.
private struct PDFDocumentPreview: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = .systemGroupedBackground
        view.document = PDFDocument(url: url)
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.document = PDFDocument(url: url)
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: Trip.self, Flight.self, Hotel.self, ItineraryItem.self, FavoritePlace.self, Expense.self, PackingItem.self,
        configurations: config
    )

    let trip = Trip(
        title: "Escapada a CDMX",
        destination: "Ciudad de México, México",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 4, to: .now) ?? .now,
        budgetLimit: 1500,
        currency: .usd,
        notes: "Llevar calzado cómodo y reservar museo Frida Kahlo con anticipación.",
        themeColor: .indigo
    )
    container.mainContext.insert(trip)

    return TripPDFExportSheet(trip: trip)
        .modelContainer(container)
}
