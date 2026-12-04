//
//  NotificationService.swift
//  OrganizadorViajes
//

import Foundation
import UserNotifications

/// Opciones predefinidas de anticipación para los recordatorios locales de vuelos y actividades.
enum ReminderLeadTime: Int, CaseIterable, Identifiable, Sendable {
    case none = 0
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60
    case threeHours = 180
    case oneDay = 1440

    var id: Int { rawValue }

    /// Opciones recomendadas para vuelos.
    static let flightOptions: [ReminderLeadTime] = [.none, .oneHour, .threeHours, .oneDay]

    /// Opciones recomendadas para actividades del itinerario.
    static let itineraryOptions: [ReminderLeadTime] = [.none, .fifteenMinutes, .thirtyMinutes, .oneHour, .oneDay]

    var displayName: String {
        switch self {
        case .none: "Sin recordatorio"
        case .fifteenMinutes: "15 minutos antes"
        case .thirtyMinutes: "30 minutos antes"
        case .oneHour: "1 hora antes"
        case .threeHours: "3 horas antes"
        case .oneDay: "1 día antes"
        }
    }

    var shortLabel: String {
        switch self {
        case .none: ""
        case .fifteenMinutes: "15 min antes"
        case .thirtyMinutes: "30 min antes"
        case .oneHour: "1 h antes"
        case .threeHours: "3 h antes"
        case .oneDay: "1 día antes"
        }
    }

    /// Convierte un valor almacenado en minutos al caso correspondiente.
    static func from(minutes: Int) -> ReminderLeadTime {
        ReminderLeadTime(rawValue: minutes) ?? .none
    }

    /// Devuelve una etiqueta breve legible para cualquier cantidad de minutos configurada.
    static func shortLabel(forMinutes minutes: Int) -> String {
        if let preset = ReminderLeadTime(rawValue: minutes) {
            return preset.shortLabel
        }
        if minutes >= 1440 {
            let days = minutes / 1440
            return days == 1 ? "1 día antes" : "\(days) días antes"
        }
        if minutes >= 60 {
            let hours = minutes / 60
            return "\(hours) h antes"
        }
        return "\(minutes) min antes"
    }
}

/// Resultado de intentar programar o actualizar una notificación local.
enum ReminderScheduleResult: Equatable, Sendable {
    case scheduled(Date)
    case disabled
    case skippedPastDate
    case permissionDenied
    case failed
}

/// Delegado ligero que permite mostrar banners y sonido cuando una notificación llega con la app abierta.
final class ForegroundNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = ForegroundNotificationDelegate()

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}

/// Servicio centralizado para gestionar permisos y recordatorios locales (`UserNotifications`)
/// asociados a vuelos y actividades del itinerario.
enum NotificationService {

    // MARK: - Configuración inicial

    /// Registra el delegado para mostrar notificaciones en primer plano.
    static func configureForegroundPresentation() {
        UNUserNotificationCenter.current().delegate = ForegroundNotificationDelegate.shared
    }

    // MARK: - Identificadores determinísticos

    static func flightNotificationID(for flightID: UUID) -> String {
        "itinera.flight.\(flightID.uuidString)"
    }

    static func itineraryNotificationID(for itemID: UUID) -> String {
        "itinera.itinerary.\(itemID.uuidString)"
    }

    // MARK: - Permisos

    static func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    static func requestAuthorizationIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                return false
            }
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    // MARK: - Programación de recordatorios

    /// Programa o actualiza el recordatorio local para un vuelo.
    /// Si no tiene recordatorio configurado, cancela cualquier notificación pendiente previa.
    @discardableResult
    static func scheduleFlightReminder(for flight: Flight, tripTitle: String) async -> ReminderScheduleResult {
        let identifier = flightNotificationID(for: flight.id)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard flight.reminderMinutesBefore > 0 else {
            return .disabled
        }

        guard let fireDate = flight.reminderDate, fireDate > Date.now else {
            return .skippedPastDate
        }

        let isAuthorized = await requestAuthorizationIfNeeded()
        guard isAuthorized else {
            return .permissionDenied
        }

        let content = UNMutableNotificationContent()
        content.title = "Vuelo \(flight.routeLabel)"
        if !tripTitle.isEmpty {
            content.subtitle = tripTitle
        }

        let flightLabel = [flight.airline, flight.flightNumber.uppercased()]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let departureTime = flight.departureDate.formatted(date: .omitted, time: .shortened)

        var details = "Tu vuelo \(flightLabel) sale a las \(departureTime)."
        if !flight.confirmationCode.isEmpty {
            details += " Reserva: \(flight.confirmationCode.uppercased())."
        }
        if !flight.seatNumber.isEmpty {
            details += " Asiento: \(flight.seatNumber.uppercased())."
        }

        content.body = details
        content.sound = .default

        return await addNotificationRequest(
            identifier: identifier,
            content: content,
            fireDate: fireDate,
            center: center
        )
    }

    /// Programa o actualiza el recordatorio local para una actividad del itinerario.
    /// Si la actividad está completada o sin aviso, cancela cualquier notificación pendiente previa.
    @discardableResult
    static func scheduleItineraryReminder(for item: ItineraryItem, tripTitle: String) async -> ReminderScheduleResult {
        let identifier = itineraryNotificationID(for: item.id)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard !item.isCompleted, item.reminderMinutesBefore > 0 else {
            return .disabled
        }

        guard let fireDate = item.reminderDate, fireDate > Date.now else {
            return .skippedPastDate
        }

        let isAuthorized = await requestAuthorizationIfNeeded()
        guard isAuthorized else {
            return .permissionDenied
        }

        let content = UNMutableNotificationContent()
        content.title = item.title
        if !tripTitle.isEmpty {
            content.subtitle = tripTitle
        }

        let activityTime = item.date.formatted(date: .omitted, time: .shortened)
        if !item.locationName.isEmpty {
            content.body = "Programado para las \(activityTime) en \(item.locationName)."
        } else {
            content.body = "Programado para las \(activityTime)."
        }
        content.sound = .default

        return await addNotificationRequest(
            identifier: identifier,
            content: content,
            fireDate: fireDate,
            center: center
        )
    }

    // MARK: - Cancelación

    static func cancelFlightReminder(flightID: UUID) {
        let identifier = flightNotificationID(for: flightID)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }

    static func cancelItineraryReminder(itemID: UUID) {
        let identifier = itineraryNotificationID(for: itemID)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }

    /// Cancela todos los recordatorios pendientes asociados a vuelos y actividades de un viaje.
    static func cancelAllReminders(for trip: Trip) {
        let flightIDs = trip.flightsList.map { flightNotificationID(for: $0.id) }
        let itineraryIDs = trip.itineraryItemsList.map { itineraryNotificationID(for: $0.id) }
        let allIDs = flightIDs + itineraryIDs
        guard !allIDs.isEmpty else { return }

        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allIDs)
        center.removeDeliveredNotifications(withIdentifiers: allIDs)
    }

    // MARK: - Utilidad privada

    private static func addNotificationRequest(
        identifier: String,
        content: UNMutableNotificationContent,
        fireDate: Date,
        center: UNUserNotificationCenter
    ) async -> ReminderScheduleResult {
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
            return .scheduled(fireDate)
        } catch {
            return .failed
        }
    }
}
