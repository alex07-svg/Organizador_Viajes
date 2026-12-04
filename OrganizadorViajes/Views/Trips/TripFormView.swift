//
//  TripFormView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Formulario reutilizable para crear un viaje nuevo o editar uno existente.
struct TripFormView: View {
    // `@Environment` nos da acceso a utilidades del sistema: cerrar el modal y guardar en SwiftData.
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    /// Si recibimos un viaje aquí, el formulario entra en modo "Edición"; si es `nil`, crea uno nuevo.
    let tripToEdit: Trip?

    // `@State` guarda los valores temporales que el usuario escribe en el formulario.
    @State private var title: String
    @State private var destination: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var budgetLimit: Double
    @State private var currency: CurrencyCode
    @State private var symbolName: String
    @State private var themeColor: TripThemeColor
    @State private var notes: String

    init(tripToEdit: Trip? = nil) {
        self.tripToEdit = tripToEdit

        let defaultStart = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
        let defaultEnd = Calendar.current.date(byAdding: .day, value: 12, to: .now) ?? .now

        _title = State(initialValue: tripToEdit?.title ?? "")
        _destination = State(initialValue: tripToEdit?.destination ?? "")
        _startDate = State(initialValue: tripToEdit?.startDate ?? defaultStart)
        _endDate = State(initialValue: tripToEdit?.endDate ?? defaultEnd)
        _budgetLimit = State(initialValue: tripToEdit?.budgetLimit ?? 0)
        _currency = State(initialValue: tripToEdit?.currency ?? .usd)
        _symbolName = State(initialValue: tripToEdit?.symbolName ?? "airplane")
        _themeColor = State(initialValue: tripToEdit?.themeColor ?? .blue)
        _notes = State(initialValue: tripToEdit?.notes ?? "")
    }

    private var isEditing: Bool {
        tripToEdit != nil
    }

    /// Validación: exige al menos un título y un destino sin contar espacios vacíos.
    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !destination.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                // Sección 1: Datos principales
                Section("Detalles del viaje") {
                    TextField("Nombre del viaje (ej. Vacaciones en Tokio)", text: $title)
                    TextField("Destino (ej. Tokio, Japón)", text: $destination)
                }

                // Sección 2: Fechas con validación automática
                Section("Fechas") {
                    DatePicker("Inicio", selection: $startDate, displayedComponents: .date)
                        .onChange(of: startDate) { _, newStart in
                            if endDate < newStart {
                                endDate = newStart
                            }
                        }

                    DatePicker("Fin", selection: $endDate, in: startDate..., displayedComponents: .date)
                }

                // Sección 3: Presupuesto y moneda
                Section("Presupuesto estimado") {
                    Picker("Moneda", selection: $currency) {
                        ForEach(CurrencyCode.allCases) { code in
                            Text(code.displayName).tag(code)
                        }
                    }

                    HStack {
                        Text("Límite")
                        Spacer()
                        TextField(
                            "0",
                            value: $budgetLimit,
                            format: .number.precision(.fractionLength(0...2))
                        )
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                    }
                }

                // Sección 4: Personalización visual (ícono y color)
                Section("Estilo de la tarjeta") {
                    symbolPicker
                    colorPicker
                }

                // Sección 5: Notas libres
                Section("Notas") {
                    TextField("Ideas, documentos importantes, recordatorios...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle(isEditing ? "Editar viaje" : "Nuevo viaje")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Actualizar" : "Guardar") {
                        saveTrip()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    // MARK: - Selectores visuales

    private var symbolPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ícono")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                ForEach(TripSymbolCatalog.options, id: \.symbol) { option in
                    let isSelected = symbolName == option.symbol
                    Button {
                        withAnimation(.snappy) {
                            symbolName = option.symbol
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: option.symbol)
                                .font(.title3)
                                .frame(width: 44, height: 44)
                                .background(
                                    isSelected ? themeColor.color : Color(.tertiarySystemFill),
                                    in: Circle()
                                )
                                .foregroundStyle(isSelected ? .white : .primary)

                            Text(option.label)
                                .font(.caption2)
                                .foregroundStyle(isSelected ? themeColor.color : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var colorPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Color")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 14) {
                ForEach(TripThemeColor.allCases) { option in
                    let isSelected = themeColor == option
                    Button {
                        withAnimation(.snappy) {
                            themeColor = option
                        }
                    } label: {
                        Circle()
                            .fill(option.gradient)
                            .frame(width: 34, height: 34)
                            .overlay {
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                            .scaleEffect(isSelected ? 1.12 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.displayName)
                }
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Persistencia con SwiftData

    private func saveTrip() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDestination = destination.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeBudget = max(budgetLimit, 0)

        if let existingTrip = tripToEdit {
            let destinationChanged = existingTrip.destination.caseInsensitiveCompare(cleanDestination) != .orderedSame

            // Modo edición: SwiftData rastrea y guarda estos cambios automáticamente.
            existingTrip.title = cleanTitle
            existingTrip.destination = cleanDestination
            existingTrip.startDate = startDate
            existingTrip.endDate = endDate
            existingTrip.budgetLimit = safeBudget
            existingTrip.currency = currency
            existingTrip.symbolName = symbolName
            existingTrip.themeColor = themeColor
            existingTrip.notes = cleanNotes

            if destinationChanged || existingTrip.coverImageURL == nil {
                existingTrip.coverImageURL = nil
                fetchCoverImage(for: existingTrip, destination: cleanDestination)
            }
        } else {
            // Modo creación: creamos la instancia y la insertamos en el contexto de SwiftData.
            let newTrip = Trip(
                title: cleanTitle,
                destination: cleanDestination,
                startDate: startDate,
                endDate: endDate,
                budgetLimit: safeBudget,
                currency: currency,
                notes: cleanNotes,
                symbolName: symbolName,
                themeColor: themeColor
            )
            modelContext.insert(newTrip)
            fetchCoverImage(for: newTrip, destination: cleanDestination)
        }

        dismiss()
    }

    /// Descarga en segundo plano una foto emblemática del destino desde Wikipedia y la guarda en el viaje.
    private func fetchCoverImage(for trip: Trip, destination: String) {
        Task { @MainActor in
            let service = DestinationImageService()
            if let imageURL = await service.fetchCoverImageURL(for: destination) {
                trip.coverImageURL = imageURL
            }
        }
    }
}

#Preview {
    TripFormView()
        .modelContainer(for: Trip.self, inMemory: true)
}
