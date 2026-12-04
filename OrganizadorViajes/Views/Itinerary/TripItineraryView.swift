//
//  TripItineraryView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Sección de Itinerario dentro del detalle de un viaje: organiza actividades día por día.
struct TripItineraryView: View {
    @Environment(\.modelContext) private var modelContext

    let trip: Trip

    /// Día seleccionado en el filtro horizontal. Si es `nil`, se muestran todos los días.
    @State private var selectedDay: Date?
    @State private var isShowingNewItemSheet = false
    @State private var dateForNewItem: Date?
    @State private var itemToEdit: ItineraryItem?

    private let calendar = Calendar.current

    // MARK: - Datos derivados (ordenados y agrupados por día)

    /// Lista de todos los días comprendidos en el viaje (Día 1, Día 2, ...).
    private var tripDays: [Date] {
        let start = calendar.startOfDay(for: trip.startDate)
        return (0..<trip.durationInDays).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: start)
        }
    }

    /// Actividades ordenadas cronológicamente y filtradas por el día seleccionado (si aplica).
    private var visibleItems: [ItineraryItem] {
        let sorted = trip.itineraryItemsList.sorted { $0.date < $1.date }
        guard let selectedDay else { return sorted }

        return sorted.filter { calendar.isDate($0.date, inSameDayAs: selectedDay) }
    }

    /// Agrupa las actividades visibles por el inicio de su día (`startOfDay`), manteniendo el orden de fechas.
    private var groupedDays: [(day: Date, items: [ItineraryItem])] {
        let dictionary = Dictionary(grouping: visibleItems) { item in
            calendar.startOfDay(for: item.date)
        }
        return dictionary.keys.sorted().map { day in
            (day: day, items: dictionary[day] ?? [])
        }
    }

    private var completedCount: Int {
        trip.itineraryItemsList.filter { $0.isCompleted }.count
    }

    private var completionProgress: Double {
        guard !trip.itineraryItemsList.isEmpty else { return 0 }
        return Double(completedCount) / Double(trip.itineraryItemsList.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Cabecera con barra de progreso y botón principal para crear actividad
            headerSummaryCard

            // Tira horizontal de días del viaje para filtrar rápidamente
            dayFilterStrip

            // Línea de tiempo agrupada por día o estado vacío
            if visibleItems.isEmpty {
                emptyItineraryCard
            } else {
                ForEach(groupedDays, id: \.day) { group in
                    daySection(day: group.day, items: group.items)
                }
            }
        }
        .sheet(isPresented: $isShowingNewItemSheet) {
            ItineraryFormView(trip: trip, defaultDate: dateForNewItem ?? selectedDay ?? trip.startDate)
        }
        .sheet(item: $itemToEdit) { item in
            ItineraryFormView(trip: trip, itemToEdit: item)
        }
    }

    // MARK: - Cabecera y filtro de días

    private var headerSummaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Progreso del itinerario")
                        .font(.subheadline.weight(.semibold))
                    Text("\(completedCount) de \(trip.itineraryItemsList.count) actividades completadas")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    dateForNewItem = selectedDay ?? trip.startDate
                    isShowingNewItemSheet = true
                } label: {
                    Label("Actividad", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                }
                .adaptiveGlassProminentButtonStyle()
                .tint(trip.themeColor.color)
            }

            if !trip.itineraryItemsList.isEmpty {
                ProgressView(value: completionProgress)
                    .tint(trip.themeColor.color)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var dayFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                dayChip(
                    title: "Todos",
                    subtitle: "\(trip.itineraryItemsList.count)",
                    isSelected: selectedDay == nil
                ) {
                    withAnimation(.snappy) {
                        selectedDay = nil
                    }
                }

                ForEach(Array(tripDays.enumerated()), id: \.element) { index, day in
                    let isSelected = selectedDay.map { calendar.isDate($0, inSameDayAs: day) } ?? false
                    dayChip(
                        title: "Día \(index + 1)",
                        subtitle: day.formatted(.dateTime.day().month(.abbreviated)),
                        isSelected: isSelected
                    ) {
                        withAnimation(.snappy) {
                            selectedDay = day
                        }
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func dayChip(
        title: String,
        subtitle: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                Text(subtitle)
                    .font(.caption2)
                    .opacity(isSelected ? 0.9 : 0.7)
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                isSelected ? trip.themeColor.color : Color(.secondarySystemGroupedBackground),
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Sección por día

    private func daySection(day: Date, items: [ItineraryItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    if let dayNumber = dayNumberLabel(for: day) {
                        Text(dayNumber)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(trip.themeColor.color)
                            .textCase(.uppercase)
                    }

                    Text(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)).capitalized)
                        .font(.headline)
                }

                Spacer()

                Button {
                    dateForNewItem = day
                    isShowingNewItemSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(trip.themeColor.color)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Agregar actividad para este día")
            }
            .padding(.horizontal, 4)

            ForEach(items) { item in
                ItineraryItemRowView(item: item) {
                    toggleCompletion(for: item)
                }
                .onTapGesture {
                    itemToEdit = item
                }
                .contextMenu {
                    Button {
                        toggleCompletion(for: item)
                    } label: {
                        Label(
                            item.isCompleted ? "Marcar pendiente" : "Marcar completada",
                            systemImage: item.isCompleted ? "circle" : "checkmark.circle"
                        )
                    }

                    Button {
                        itemToEdit = item
                    } label: {
                        Label("Editar actividad", systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        deleteItem(item)
                    } label: {
                        Label("Eliminar actividad", systemImage: "trash")
                    }
                }
            }
        }
    }

    private var emptyItineraryCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.plus")
                .font(.largeTitle)
                .foregroundStyle(trip.themeColor.color)

            Text(selectedDay == nil ? "Tu itinerario está vacío" : "Sin planes para este día")
                .font(.headline)

            Text(
                selectedDay == nil
                ? "Agrega museos, restaurantes, traslados o paseos para organizar tu viaje hora por hora."
                : "Agrega una actividad para este día o vuelve a \"Todos\" para ver el itinerario completo."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Button {
                dateForNewItem = selectedDay ?? trip.startDate
                isShowingNewItemSheet = true
            } label: {
                Label("Agregar primera actividad", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
            }
            .adaptiveGlassButtonStyle()
            .tint(trip.themeColor.color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Helpers

    /// Devuelve "Día 1", "Día 2", etc. si la fecha cae dentro del rango del viaje.
    private func dayNumberLabel(for day: Date) -> String? {
        let start = calendar.startOfDay(for: trip.startDate)
        let target = calendar.startOfDay(for: day)
        guard let offset = calendar.dateComponents([.day], from: start, to: target).day else {
            return nil
        }
        if offset >= 0 && offset < trip.durationInDays {
            return "Día \(offset + 1)"
        }
        return nil
    }

    private func toggleCompletion(for item: ItineraryItem) {
        withAnimation(.snappy) {
            item.isCompleted.toggle()
        }

        if item.isCompleted {
            NotificationService.cancelItineraryReminder(itemID: item.id)
        } else if item.hasReminder {
            let tripTitle = trip.title
            Task {
                _ = await NotificationService.scheduleItineraryReminder(for: item, tripTitle: tripTitle)
            }
        }
    }

    private func deleteItem(_ item: ItineraryItem) {
        NotificationService.cancelItineraryReminder(itemID: item.id)
        withAnimation {
            trip.removeItineraryItem(item)
            modelContext.delete(item)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Trip.self, ItineraryItem.self, configurations: config)

    let start = Calendar.current.startOfDay(for: .now)
    let end = Calendar.current.date(byAdding: .day, value: 3, to: start) ?? start

    let trip = Trip(
        title: "Escapada a Madrid",
        destination: "Madrid, España",
        startDate: start,
        endDate: end,
        themeColor: .teal
    )
    container.mainContext.insert(trip)

    let morning = Calendar.current.date(byAdding: .hour, value: 10, to: start) ?? start
    let lunch = Calendar.current.date(byAdding: .hour, value: 14, to: start) ?? start

    let item1 = ItineraryItem(
        title: "Visita al Palacio Real",
        date: morning,
        locationName: "Calle de Bailén",
        category: .sightseeing,
        isCompleted: true,
        trip: trip
    )
    let item2 = ItineraryItem(
        title: "Tapas en La Latina",
        date: lunch,
        locationName: "Cava Baja",
        category: .food,
        trip: trip
    )
    container.mainContext.insert(item1)
    container.mainContext.insert(item2)
    trip.addItineraryItem(item1)
    trip.addItineraryItem(item2)

    return ScrollView {
        TripItineraryView(trip: trip)
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .environment(StoreManager())
    .modelContainer(container)
}
