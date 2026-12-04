//
//  ItineraryFormView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI
import UIKit

/// Formulario modal para crear una actividad nueva o editar una existente en el itinerario.
struct ItineraryFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(StoreManager.self) private var storeManager

    let trip: Trip
    let itemToEdit: ItineraryItem?

    @State private var title: String
    @State private var date: Date
    @State private var locationName: String
    @State private var category: ItineraryCategory
    @State private var notes: String
    @State private var isCompleted: Bool
    @State private var reminderLeadTime: ReminderLeadTime
    @State private var isSaving = false
    @State private var isShowingPermissionAlert = false
    @State private var isShowingPaywall = false

    init(trip: Trip, defaultDate: Date? = nil, itemToEdit: ItineraryItem? = nil) {
        self.trip = trip
        self.itemToEdit = itemToEdit

        let baseDay = defaultDate ?? trip.startDate
        let suggestedDate = Calendar.current.date(
            bySettingHour: 10,
            minute: 0,
            second: 0,
            of: baseDay
        ) ?? baseDay

        _title = State(initialValue: itemToEdit?.title ?? "")
        _date = State(initialValue: itemToEdit?.date ?? suggestedDate)
        _locationName = State(initialValue: itemToEdit?.locationName ?? "")
        _category = State(initialValue: itemToEdit?.category ?? .sightseeing)
        _notes = State(initialValue: itemToEdit?.notes ?? "")
        _isCompleted = State(initialValue: itemToEdit?.isCompleted ?? false)
        _reminderLeadTime = State(
            initialValue: ReminderLeadTime.from(minutes: itemToEdit?.reminderMinutesBefore ?? 0)
        )
    }

    private var isEditing: Bool {
        itemToEdit != nil
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var scheduledReminderPreviewDate: Date? {
        guard reminderLeadTime != .none else { return nil }
        return Calendar.current.date(byAdding: .minute, value: -reminderLeadTime.rawValue, to: date)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Actividad") {
                    TextField("Título (ej. Tour por el centro histórico)", text: $title)
                    TextField("Lugar o dirección (opcional)", text: $locationName)
                }

                Section("Fecha y hora") {
                    DatePicker("Cuándo", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }

                Section {
                    if storeManager.isPro || reminderLeadTime != .none {
                        Picker(selection: $reminderLeadTime) {
                            ForEach(ReminderLeadTime.itineraryOptions) { option in
                                Text(option.displayName).tag(option)
                            }
                        } label: {
                            Label("Aviso previo", systemImage: "bell.badge")
                        }
                    } else {
                        Button {
                            isShowingPaywall = true
                        } label: {
                            HStack {
                                Label("Aviso previo", systemImage: "bell.badge")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("PRO")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(.indigo, in: Capsule())
                            }
                        }
                    }
                } header: {
                    Text("Recordatorio")
                } footer: {
                    if !storeManager.isPro && reminderLeadTime == .none {
                        Text("Activa Itinera Pro para recibir recordatorios locales antes de tus actividades.")
                    } else if let fireDate = scheduledReminderPreviewDate {
                        if isCompleted {
                            Text("Esta actividad está marcada como completada; el recordatorio quedará pausado.")
                        } else if fireDate <= Date.now {
                            Text("La hora de este recordatorio ya pasó. Ajusta la fecha o el aviso para recibir la notificación.")
                                .foregroundStyle(.orange)
                        } else {
                            Text("Recibirás una notificación el \(fireDate.formatted(date: .abbreviated, time: .shortened)).")
                        }
                    }
                }

                Section("Categoría") {
                    categoryGrid
                }

                if isEditing {
                    Section("Estado") {
                        Toggle("Actividad completada", isOn: $isCompleted)
                    }
                }

                Section("Notas") {
                    TextField("Entradas, vestimenta, recomendaciones...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle(isEditing ? "Editar actividad" : "Nueva actividad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                    .disabled(isSaving)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Actualizar" : "Guardar") {
                        Task {
                            await saveItem()
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave || isSaving)
                }
            }
            .sheet(isPresented: $isShowingPaywall) {
                PaywallView(highlightedFeature: .reminders)
            }
            .alert("Notificaciones desactivadas", isPresented: $isShowingPermissionAlert) {
                Button("Ahora no", role: .cancel) {
                    dismiss()
                }
                Button("Abrir Ajustes") {
                    if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                        openURL(settingsURL)
                    }
                    dismiss()
                }
            } message: {
                Text("La actividad se guardó correctamente, pero los permisos de notificación están desactivados en Ajustes. Actívalos para recibir recordatorios.")
            }
        }
    }

    // MARK: - Selector visual de categorías

    private var categoryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(ItineraryCategory.allCases) { option in
                let isSelected = category == option
                Button {
                    withAnimation(.snappy) {
                        category = option
                    }
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: option.symbolName)
                            .font(.headline)
                            .frame(width: 38, height: 38)
                            .background(
                                isSelected ? option.tintColor : option.tintColor.opacity(0.14),
                                in: Circle()
                            )
                            .foregroundStyle(isSelected ? .white : option.tintColor)

                        Text(option.displayName)
                            .font(.caption2.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? option.tintColor : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        isSelected ? option.tintColor.opacity(0.1) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Persistencia con SwiftData

    private func saveItem() async {
        guard !isSaving else { return }
        isSaving = true

        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLocation = locationName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        let savedItem: ItineraryItem
        if let existingItem = itemToEdit {
            existingItem.title = cleanTitle
            existingItem.date = date
            existingItem.locationName = cleanLocation
            existingItem.category = category
            existingItem.notes = cleanNotes
            existingItem.isCompleted = isCompleted
            existingItem.reminderMinutesBefore = reminderLeadTime.rawValue
            savedItem = existingItem
        } else {
            let newItem = ItineraryItem(
                title: cleanTitle,
                date: date,
                locationName: cleanLocation,
                category: category,
                notes: cleanNotes,
                isCompleted: isCompleted,
                reminderMinutesBefore: reminderLeadTime.rawValue,
                trip: trip
            )
            modelContext.insert(newItem)
            trip.addItineraryItem(newItem)
            savedItem = newItem
        }

        let result = await NotificationService.scheduleItineraryReminder(
            for: savedItem,
            tripTitle: trip.title
        )

        if result == .permissionDenied {
            savedItem.reminderMinutesBefore = 0
            isShowingPermissionAlert = true
            isSaving = false
        } else {
            dismiss()
        }
    }
}

#Preview {
    let sampleTrip = Trip(
        title: "Escapada a Madrid",
        destination: "Madrid, España",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 4, to: .now) ?? .now
    )
    ItineraryFormView(trip: sampleTrip)
        .environment(StoreManager())
        .modelContainer(for: [Trip.self, ItineraryItem.self], inMemory: true)
}
