//
//  ItineraryItemRowView.swift
//  OrganizadorViajes
//

import SwiftUI

/// Extensión visual de `ItineraryCategory` para asignar un color característico a cada categoría.
extension ItineraryCategory {
    var tintColor: Color {
        switch self {
        case .sightseeing: .blue
        case .food: .orange
        case .transport: .indigo
        case .activity: .purple
        case .shopping: .pink
        case .other: .teal
        }
    }
}

/// Fila estilo línea de tiempo para mostrar una actividad del itinerario diario.
struct ItineraryItemRowView: View {
    let item: ItineraryItem
    let onToggleCompleted: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Columna izquierda: hora y botón de completado (checklist)
            VStack(spacing: 8) {
                Text(item.date.formatted(.dateTime.hour().minute()))
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)

                Button(action: onToggleCompleted) {
                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(item.isCompleted ? .green : item.category.tintColor)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.isCompleted ? "Marcar como pendiente" : "Marcar como completada")
            }
            .frame(width: 52)

            // Columna principal: tarjeta de la actividad
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .strikethrough(item.isCompleted, color: .secondary)
                        .foregroundStyle(item.isCompleted ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    // Insignia de categoría con ícono SF Symbol
                    Label(item.category.displayName, systemImage: item.category.symbolName)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(item.category.tintColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(item.category.tintColor.opacity(0.14), in: Capsule())
                }

                if !item.locationName.isEmpty || (item.hasReminder && !item.isCompleted) {
                    HStack(spacing: 10) {
                        if !item.locationName.isEmpty {
                            Label(item.locationName, systemImage: "mappin.and.ellipse")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        if item.hasReminder && !item.isCompleted {
                            let isUpcoming = (item.reminderDate ?? .distantPast) > Date.now
                            Label(
                                ReminderLeadTime.shortLabel(forMinutes: item.reminderMinutesBefore),
                                systemImage: "bell.fill"
                            )
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(isUpcoming ? item.category.tintColor : .secondary)
                            .lineLimit(1)
                        }
                    }
                }

                if !item.notes.isEmpty {
                    Text(item.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .padding(14)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .opacity(item.isCompleted ? 0.72 : 1.0)
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        ItineraryItemRowView(
            item: ItineraryItem(
                title: "Visitar Museo del Prado",
                date: .now,
                locationName: "Paseo del Prado, Madrid",
                category: .sightseeing,
                notes: "Llevar entradas descargadas en el iPhone.",
                isCompleted: false
            ),
            onToggleCompleted: {}
        )

        ItineraryItemRowView(
            item: ItineraryItem(
                title: "Almuerzo en Mercado de San Miguel",
                date: Calendar.current.date(byAdding: .hour, value: 3, to: .now) ?? .now,
                locationName: "Plaza de San Miguel",
                category: .food,
                isCompleted: true
            ),
            onToggleCompleted: {}
        )
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}
