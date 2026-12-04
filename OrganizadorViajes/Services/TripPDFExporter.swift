//
//  TripPDFExporter.swift
//  OrganizadorViajes
//

import Foundation
import PDFKit
import UIKit

/// Opciones configurables para decidir qué secciones incluir en el PDF del viaje.
struct TripPDFExportOptions: Equatable, Sendable {
    var includeBookings: Bool
    var includeItinerary: Bool
    var includeBudget: Bool
    var includePacking: Bool

    nonisolated init(
        includeBookings: Bool = true,
        includeItinerary: Bool = true,
        includeBudget: Bool = true,
        includePacking: Bool = true
    ) {
        self.includeBookings = includeBookings
        self.includeItinerary = includeItinerary
        self.includeBudget = includeBudget
        self.includePacking = includePacking
    }

    var hasAnySectionSelected: Bool {
        includeBookings || includeItinerary || includeBudget || includePacking
    }
}

/// Servicio encargado de generar un archivo PDF multipágina y limpio con la información del viaje.
enum TripPDFExporter {
    /// Genera el documento PDF en el directorio temporal y devuelve su URL lista para `ShareLink`.
    @MainActor
    static func generatePDF(for trip: Trip, options: TripPDFExportOptions = TripPDFExportOptions()) throws -> URL {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // Carta US / compatible A4
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextCreator as String: "Itinera",
            kCGPDFContextAuthor as String: "Itinera",
            kCGPDFContextTitle as String: trip.title
        ]

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        let accent = uiColor(for: trip.themeColor)

        let data = renderer.pdfData { context in
            let writer = PDFPageWriter(context: context, pageRect: pageRect, accentColor: accent)
            writer.beginFirstPage()

            // 1. Cabecera del viaje
            writer.drawTripBanner(trip: trip)

            // 2. Notas generales (si existen)
            let notes = trip.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if !notes.isEmpty {
                writer.drawSectionHeader("Notas del viaje")
                writer.drawParagraph(notes, color: .secondaryLabel)
                writer.addSpacing(12)
            }

            // 3. Resumen de presupuesto y gastos
            if options.includeBudget {
                drawBudgetSection(for: trip, writer: writer)
            }

            // 4. Reservas (vuelos y hoteles)
            if options.includeBookings {
                drawBookingsSection(for: trip, writer: writer)
            }

            // 5. Itinerario día por día
            if options.includeItinerary {
                drawItinerarySection(for: trip, writer: writer)
            }

            // 6. Lista de equipaje
            if options.includePacking {
                drawPackingSection(for: trip, writer: writer)
            }

            writer.finishCurrentPageFooter()
        }

        let filename = sanitizedFilename(for: trip.title)
        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    // MARK: - Secciones del PDF

    @MainActor
    private static func drawBudgetSection(for trip: Trip, writer: PDFPageWriter) {
        writer.drawSectionHeader(
            "Presupuesto y gastos",
            subtitle: "Moneda: \(trip.currency.rawValue)"
        )

        var summaryRows: [(String, String, UIColor)] = [
            ("Total gastado", formatCurrency(trip.totalSpent, code: trip.currency.rawValue), .label),
            ("Vuelos", formatCurrency(trip.totalFlightsCost, code: trip.currency.rawValue), .secondaryLabel),
            ("Alojamiento", formatCurrency(trip.totalHotelsCost, code: trip.currency.rawValue), .secondaryLabel),
            ("Gastos adicionales", formatCurrency(trip.totalExtraExpenses, code: trip.currency.rawValue), .secondaryLabel)
        ]

        if trip.budgetLimit > 0 {
            summaryRows.insert(
                ("Presupuesto límite", formatCurrency(trip.budgetLimit, code: trip.currency.rawValue), .label),
                at: 0
            )
            let remainingLabel = trip.remainingBudget >= 0 ? "Disponible" : "Excedido por"
            let remainingColor: UIColor = trip.remainingBudget >= 0 ? .systemGreen : .systemRed
            summaryRows.append((
                remainingLabel,
                formatCurrency(abs(trip.remainingBudget), code: trip.currency.rawValue),
                remainingColor
            ))
        }

        writer.drawSummaryCard(rows: summaryRows)

        let sortedExpenses = trip.expensesList.sorted { $0.date < $1.date }
        if !sortedExpenses.isEmpty {
            writer.drawSubheading("Detalle de gastos (\(sortedExpenses.count))")
            for expense in sortedExpenses {
                let dateText = expense.date.formatted(.dateTime.day().month(.abbreviated))
                let subtitle = "\(expense.category.displayName) · \(dateText)"
                let amountText = formatCurrency(expense.amount, code: trip.currency.rawValue)
                writer.drawItemRow(
                    title: expense.title,
                    subtitle: subtitle,
                    trailing: amountText,
                    note: expense.notes
                )
            }
        }

        writer.addSpacing(14)
    }

    @MainActor
    private static func drawBookingsSection(for trip: Trip, writer: PDFPageWriter) {
        let flights = trip.flightsList.sorted { $0.departureDate < $1.departureDate }
        let hotels = trip.hotelsList.sorted { $0.checkInDate < $1.checkInDate }

        writer.drawSectionHeader(
            "Reservas",
            subtitle: "\(flights.count) vuelos · \(hotels.count) alojamientos"
        )

        if flights.isEmpty && hotels.isEmpty {
            writer.drawParagraph("No hay vuelos ni alojamientos registrados en este viaje.", color: .secondaryLabel)
            writer.addSpacing(12)
            return
        }

        if !flights.isEmpty {
            writer.drawSubheading("Vuelos")
            for flight in flights {
                let departure = flight.departureDate.formatted(.dateTime.day().month(.abbreviated).hour().minute())
                let arrival = flight.arrivalDate.formatted(.dateTime.day().month(.abbreviated).hour().minute())
                var metaParts = ["\(departure) → \(arrival)"]
                if !flight.confirmationCode.isEmpty {
                    metaParts.append("Cód: \(flight.confirmationCode)")
                }
                if !flight.seatNumber.isEmpty {
                    metaParts.append("Asiento: \(flight.seatNumber)")
                }

                let costText = flight.cost > 0 ? formatCurrency(flight.cost, code: trip.currency.rawValue) : ""
                writer.drawItemRow(
                    title: "\(flight.routeLabel) · \(flight.airline) \(flight.flightNumber)",
                    subtitle: metaParts.joined(separator: "  ·  "),
                    trailing: costText,
                    note: flight.notes
                )
            }
        }

        if !hotels.isEmpty {
            writer.drawSubheading("Alojamientos")
            for hotel in hotels {
                let checkIn = hotel.checkInDate.formatted(.dateTime.day().month(.abbreviated))
                let checkOut = hotel.checkOutDate.formatted(.dateTime.day().month(.abbreviated))
                var metaParts = [
                    "\(checkIn) – \(checkOut) (\(hotel.nights) \(hotel.nights == 1 ? "noche" : "noches"))"
                ]
                if !hotel.address.isEmpty {
                    metaParts.append(hotel.address)
                }
                if !hotel.confirmationCode.isEmpty {
                    metaParts.append("Cód: \(hotel.confirmationCode)")
                }

                let costText = hotel.cost > 0 ? formatCurrency(hotel.cost, code: trip.currency.rawValue) : ""
                writer.drawItemRow(
                    title: hotel.name,
                    subtitle: metaParts.joined(separator: "  ·  "),
                    trailing: costText,
                    note: hotel.notes
                )
            }
        }

        writer.addSpacing(14)
    }

    @MainActor
    private static func drawItinerarySection(for trip: Trip, writer: PDFPageWriter) {
        let items = trip.itineraryItemsList.sorted { $0.date < $1.date }
        writer.drawSectionHeader(
            "Itinerario diario",
            subtitle: "\(items.count) \(items.count == 1 ? "actividad" : "actividades")"
        )

        if items.isEmpty {
            writer.drawParagraph("No hay actividades programadas en el itinerario.", color: .secondaryLabel)
            writer.addSpacing(12)
            return
        }

        let calendar = Calendar.current
        let grouped = Dictionary(grouping: items) { calendar.startOfDay(for: $0.date) }
        let sortedDays = grouped.keys.sorted()

        for (index, day) in sortedDays.enumerated() {
            let dayTitle = "Día \(index + 1) — \(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))"
            writer.drawSubheading(dayTitle.capitalized)

            for item in grouped[day] ?? [] {
                let timeText = item.date.formatted(.dateTime.hour().minute())
                let statusMark = item.isCompleted ? "✓" : "○"
                var subtitleParts = [item.category.displayName]
                if !item.locationName.isEmpty {
                    subtitleParts.append(item.locationName)
                }

                writer.drawItemRow(
                    title: "\(statusMark)  \(item.title)",
                    subtitle: subtitleParts.joined(separator: "  ·  "),
                    trailing: timeText,
                    note: item.notes
                )
            }
        }

        writer.addSpacing(14)
    }

    @MainActor
    private static func drawPackingSection(for trip: Trip, writer: PDFPageWriter) {
        let items = trip.packingItemsList
        let packedCount = items.filter { $0.isPacked }.count

        writer.drawSectionHeader(
            "Lista de equipaje",
            subtitle: items.isEmpty ? "Sin artículos" : "\(packedCount) de \(items.count) empacados"
        )

        if items.isEmpty {
            writer.drawParagraph("Aún no se han agregado artículos a la maleta.", color: .secondaryLabel)
            writer.addSpacing(12)
            return
        }

        for category in PackingCategory.allCases {
            let categoryItems = items
                .filter { $0.category == category }
                .sorted { $0.createdAt < $1.createdAt }
            guard !categoryItems.isEmpty else { continue }

            writer.drawSubheading(category.displayName)
            for item in categoryItems {
                let box = item.isPacked ? "[✓]" : "[ ]"
                let qtySuffix = item.quantity > 1 ? " (×\(item.quantity))" : ""
                writer.drawItemRow(
                    title: "\(box)  \(item.name)\(qtySuffix)",
                    subtitle: "",
                    trailing: item.isPacked ? "Listo" : "Pendiente",
                    note: item.notes
                )
            }
        }

        writer.addSpacing(10)
    }

    // MARK: - Utilidades

    private static func formatCurrency(_ amount: Double, code: String) -> String {
        amount.formatted(.currency(code: code).precision(.fractionLength(0...2)))
    }

    private static func sanitizedFilename(for title: String) -> String {
        let folded = title
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_ "))
        let cleaned = folded
            .unicodeScalars
            .filter { allowed.contains($0) }
            .map { Character($0) }
        let collapsed = String(cleaned)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "-")

        let slug = collapsed.isEmpty ? "Viaje" : collapsed
        return "Itinera-\(slug).pdf"
    }

    private static func uiColor(for theme: TripThemeColor) -> UIColor {
        switch theme {
        case .blue: .systemBlue
        case .indigo: .systemIndigo
        case .teal: .systemTeal
        case .orange: .systemOrange
        case .pink: .systemPink
        case .green: .systemGreen
        }
    }
}

// MARK: - Motor de dibujo paginado

/// Ayudante de dibujo sobre `UIGraphicsPDFRendererContext` con saltos de página automáticos.
private final class PDFPageWriter {
    private let context: UIGraphicsPDFRendererContext
    private let pageRect: CGRect
    private let accentColor: UIColor

    private let margin: CGFloat = 44
    private let footerHeight: CGFloat = 28
    private var cursorY: CGFloat = 44
    private var pageNumber = 0

    private var contentWidth: CGFloat {
        pageRect.width - (margin * 2)
    }

    private var maxContentY: CGFloat {
        pageRect.height - margin - footerHeight
    }

    init(context: UIGraphicsPDFRendererContext, pageRect: CGRect, accentColor: UIColor) {
        self.context = context
        self.pageRect = pageRect
        self.accentColor = accentColor
    }

    func beginFirstPage() {
        pageNumber = 1
        context.beginPage()
        cursorY = margin
    }

    func finishCurrentPageFooter() {
        drawFooter()
    }

    func addSpacing(_ points: CGFloat) {
        cursorY += points
    }

    private func ensureSpace(_ neededHeight: CGFloat) {
        if cursorY + neededHeight > maxContentY {
            drawFooter()
            pageNumber += 1
            context.beginPage()
            cursorY = margin
        }
    }

    private func drawFooter() {
        let dividerY = pageRect.height - margin - footerHeight + 6
        let linePath = UIBezierPath()
        linePath.move(to: CGPoint(x: margin, y: dividerY))
        linePath.addLine(to: CGPoint(x: pageRect.width - margin, y: dividerY))
        UIColor.separator.setStroke()
        linePath.lineWidth = 0.5
        linePath.stroke()

        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9, weight: .regular),
            .foregroundColor: UIColor.tertiaryLabel
        ]
        let leftText = "Generado con Itinera" as NSString
        leftText.draw(at: CGPoint(x: margin, y: dividerY + 6), withAttributes: attrs)

        let rightText = "Página \(pageNumber)" as NSString
        let rightSize = rightText.size(withAttributes: attrs)
        rightText.draw(
            at: CGPoint(x: pageRect.width - margin - rightSize.width, y: dividerY + 6),
            withAttributes: attrs
        )
    }

    @MainActor
    func drawTripBanner(trip: Trip) {
        let bannerHeight: CGFloat = 108
        ensureSpace(bannerHeight + 16)

        let bannerRect = CGRect(x: margin, y: cursorY, width: contentWidth, height: bannerHeight)
        let bannerPath = UIBezierPath(roundedRect: bannerRect, cornerRadius: 14)
        accentColor.withAlphaComponent(0.11).setFill()
        bannerPath.fill()

        accentColor.withAlphaComponent(0.28).setStroke()
        bannerPath.lineWidth = 1
        bannerPath.stroke()

        let innerX = bannerRect.minX + 18
        let innerWidth = bannerRect.width - 36

        let brandAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .bold),
            .foregroundColor: accentColor,
            .kern: 1.2
        ]
        ("ITINERA · GUÍA DE VIAJE" as NSString).draw(
            at: CGPoint(x: innerX, y: bannerRect.minY + 14),
            withAttributes: brandAttrs
        )

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 22, weight: .bold),
            .foregroundColor: UIColor.label
        ]
        let titleRect = CGRect(x: innerX, y: bannerRect.minY + 32, width: innerWidth, height: 28)
        (trip.title as NSString).draw(
            with: titleRect,
            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
            attributes: titleAttrs,
            context: nil
        )

        let destinationAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .medium),
            .foregroundColor: UIColor.secondaryLabel
        ]
        (trip.destination as NSString).draw(
            at: CGPoint(x: innerX, y: bannerRect.minY + 62),
            withAttributes: destinationAttrs
        )

        let durationText = "\(trip.durationInDays) \(trip.durationInDays == 1 ? "día" : "días")"
        let metaText = "\(trip.formattedDateRange)  ·  \(durationText)  ·  Divisa: \(trip.currency.rawValue)"
        let metaAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: accentColor
        ]
        (metaText as NSString).draw(
            at: CGPoint(x: innerX, y: bannerRect.minY + 83),
            withAttributes: metaAttrs
        )

        cursorY = bannerRect.maxY + 20
    }

    func drawSectionHeader(_ title: String, subtitle: String? = nil) {
        ensureSpace(40)

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 15, weight: .bold),
            .foregroundColor: accentColor
        ]
        (title as NSString).draw(at: CGPoint(x: margin, y: cursorY), withAttributes: titleAttrs)

        if let subtitle, !subtitle.isEmpty {
            let subAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .medium),
                .foregroundColor: UIColor.secondaryLabel
            ]
            let size = (subtitle as NSString).size(withAttributes: subAttrs)
            (subtitle as NSString).draw(
                at: CGPoint(x: pageRect.width - margin - size.width, y: cursorY + 3),
                withAttributes: subAttrs
            )
        }

        cursorY += 22
        let divider = UIBezierPath()
        divider.move(to: CGPoint(x: margin, y: cursorY))
        divider.addLine(to: CGPoint(x: pageRect.width - margin, y: cursorY))
        accentColor.withAlphaComponent(0.35).setStroke()
        divider.lineWidth = 1
        divider.stroke()

        cursorY += 10
    }

    func drawSubheading(_ title: String) {
        ensureSpace(24)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: UIColor.label
        ]
        (title as NSString).draw(at: CGPoint(x: margin, y: cursorY), withAttributes: attrs)
        cursorY += 18
    }

    func drawParagraph(_ text: String, color: UIColor) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .regular),
            .foregroundColor: color
        ]
        let height = measureHeight(text, width: contentWidth, attributes: attrs)
        ensureSpace(height + 6)
        (text as NSString).draw(
            with: CGRect(x: margin, y: cursorY, width: contentWidth, height: height + 2),
            options: [.usesLineFragmentOrigin],
            attributes: attrs,
            context: nil
        )
        cursorY += height + 6
    }

    func drawSummaryCard(rows: [(String, String, UIColor)]) {
        let rowHeight: CGFloat = 20
        let cardHeight = CGFloat(rows.count) * rowHeight + 20
        ensureSpace(cardHeight + 12)

        let cardRect = CGRect(x: margin, y: cursorY, width: contentWidth, height: cardHeight)
        let path = UIBezierPath(roundedRect: cardRect, cornerRadius: 10)
        UIColor.secondarySystemBackground.setFill()
        path.fill()

        var rowY = cardRect.minY + 10
        for (index, row) in rows.enumerated() {
            let isHighlight = index == 0 || index == rows.count - 1
            let labelAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: isHighlight ? .semibold : .regular),
                .foregroundColor: isHighlight ? UIColor.label : UIColor.secondaryLabel
            ]
            let valueAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: isHighlight ? .bold : .medium),
                .foregroundColor: row.2
            ]

            (row.0 as NSString).draw(at: CGPoint(x: cardRect.minX + 14, y: rowY), withAttributes: labelAttrs)

            let valueSize = (row.1 as NSString).size(withAttributes: valueAttrs)
            (row.1 as NSString).draw(
                at: CGPoint(x: cardRect.maxX - 14 - valueSize.width, y: rowY),
                withAttributes: valueAttrs
            )

            rowY += rowHeight
        }

        cursorY = cardRect.maxY + 12
    }

    func drawItemRow(title: String, subtitle: String, trailing: String, note: String) {
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11.5, weight: .semibold),
            .foregroundColor: UIColor.label
        ]
        let subtitleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .regular),
            .foregroundColor: UIColor.secondaryLabel
        ]
        let trailingAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: UIColor.label
        ]
        let noteAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.italicSystemFont(ofSize: 9.5),
            .foregroundColor: UIColor.tertiaryLabel
        ]

        let trailingWidth = trailing.isEmpty ? 0 : (trailing as NSString).size(withAttributes: trailingAttrs).width + 12
        let leftWidth = max(contentWidth - trailingWidth, 120)

        let titleHeight = measureHeight(title, width: leftWidth, attributes: titleAttrs)
        let subtitleHeight = subtitle.isEmpty ? 0 : measureHeight(subtitle, width: contentWidth, attributes: subtitleAttrs) + 2
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let noteHeight = trimmedNote.isEmpty ? 0 : measureHeight(trimmedNote, width: contentWidth, attributes: noteAttrs) + 2

        let totalHeight = titleHeight + subtitleHeight + noteHeight + 10
        ensureSpace(totalHeight)

        (title as NSString).draw(
            with: CGRect(x: margin, y: cursorY, width: leftWidth, height: titleHeight + 2),
            options: [.usesLineFragmentOrigin],
            attributes: titleAttrs,
            context: nil
        )

        if !trailing.isEmpty {
            let trailingSize = (trailing as NSString).size(withAttributes: trailingAttrs)
            (trailing as NSString).draw(
                at: CGPoint(x: pageRect.width - margin - trailingSize.width, y: cursorY),
                withAttributes: trailingAttrs
            )
        }

        var localY = cursorY + titleHeight + 2

        if !subtitle.isEmpty {
            (subtitle as NSString).draw(
                with: CGRect(x: margin, y: localY, width: contentWidth, height: subtitleHeight),
                options: [.usesLineFragmentOrigin],
                attributes: subtitleAttrs,
                context: nil
            )
            localY += subtitleHeight
        }

        if !trimmedNote.isEmpty {
            (trimmedNote as NSString).draw(
                with: CGRect(x: margin, y: localY, width: contentWidth, height: noteHeight),
                options: [.usesLineFragmentOrigin],
                attributes: noteAttrs,
                context: nil
            )
            localY += noteHeight
        }

        // Separador sutil entre filas
        let lineY = localY + 4
        let separator = UIBezierPath()
        separator.move(to: CGPoint(x: margin, y: lineY))
        separator.addLine(to: CGPoint(x: pageRect.width - margin, y: lineY))
        UIColor.separator.withAlphaComponent(0.35).setStroke()
        separator.lineWidth = 0.5
        separator.stroke()

        cursorY = lineY + 6
    }

    private func measureHeight(_ text: String, width: CGFloat, attributes: [NSAttributedString.Key: Any]) -> CGFloat {
        let rect = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes,
            context: nil
        )
        return ceil(rect.height)
    }
}
