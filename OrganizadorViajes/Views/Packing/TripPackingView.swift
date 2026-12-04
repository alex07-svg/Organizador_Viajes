//
//  TripPackingView.swift
//  OrganizadorViajes
//

import SwiftData
import SwiftUI

/// Filtro rápido para visualizar los artículos de equipaje según su estado.
private enum PackingFilter: String, CaseIterable, Identifiable {
    case all = "Todos"
    case pending = "Pendientes"
    case packed = "Listos"

    var id: String { rawValue }
}

/// Extensión visual de `PackingCategory` (se mantiene en `Views/` para no acoplar `Models/` a SwiftUI).
extension PackingCategory {
    var tintColor: Color {
        switch self {
        case .documents: .indigo
        case .clothing: .blue
        case .electronics: .purple
        case .toiletries: .teal
        case .accessories: .orange
        case .other: .gray
        }
    }
}

/// Sección de lista de equipaje / maleta asociada a un viaje.
/// Permite llevar un checklist agrupado por categoría y cargar sugerencias rápidas en un toque.
struct TripPackingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var storeManager

    let trip: Trip

    @State private var selectedFilter: PackingFilter = .all
    @State private var isShowingNewItemSheet = false
    @State private var itemToEdit: PackingItem?
    @State private var isShowingPaywall = false

    private var allItems: [PackingItem] {
        trip.packingItemsList.sorted {
            if $0.isPacked != $1.isPacked {
                return !$0.isPacked
            }
            return $0.createdAt < $1.createdAt
        }
    }

    private var visibleItems: [PackingItem] {
        switch selectedFilter {
        case .all:
            allItems
        case .pending:
            allItems.filter { !$0.isPacked }
        case .packed:
            allItems.filter { $0.isPacked }
        }
    }

    private var groupedCategories: [(category: PackingCategory, items: [PackingItem])] {
        PackingCategory.allCases.compactMap { category in
            let items = visibleItems.filter { $0.category == category }
            return items.isEmpty ? nil : (category, items)
        }
    }

    private var packedCount: Int {
        allItems.filter { $0.isPacked }.count
    }

    private var packingProgress: Double {
        guard !allItems.isEmpty else { return 0 }
        return Double(packedCount) / Double(allItems.count)
    }

    var body: some View {
        VStack(spacing: 16) {
            progressCard

            if allItems.isEmpty {
                emptyStateCard
            } else {
                filterBar
                if visibleItems.isEmpty {
                    filteredEmptyCard
                } else {
                    groupedList
                }
            }
        }
        .sheet(isPresented: $isShowingNewItemSheet) {
            PackingFormView(trip: trip)
        }
        .sheet(item: $itemToEdit) { item in
            PackingFormView(trip: trip, itemToEdit: item)
        }
        .sheet(isPresented: $isShowingPaywall) {
            PaywallView(highlightedFeature: .packingTemplates)
        }
    }

    // MARK: - Subvistas

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Progreso de tu maleta")
                        .font(.subheadline.weight(.semibold))

                    Text(
                        allItems.isEmpty
                        ? "Aún no has agregado artículos"
                        : "\(packedCount) de \(allItems.count) artículos empacados"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: 8) {
                    Menu {
                        Section(storeManager.isPro ? "Agregar sugerencias" : "Plantillas rápidas (Pro)") {
                            ForEach(PackingPreset.allCases) { preset in
                                Button {
                                    applyPreset(preset)
                                } label: {
                                    Label(preset.title, systemImage: preset.symbolName)
                                }
                            }
                        }

                        if packedCount > 0 {
                            Divider()
                            Button {
                                resetPackedState()
                            } label: {
                                Label("Desmarcar todo", systemImage: "arrow.counterclockwise")
                            }
                        }
                    } label: {
                        Image(systemName: "sparkles")
                            .font(.subheadline.weight(.semibold))
                    }
                    .adaptiveGlassButtonStyle()
                    .accessibilityLabel("Plantillas rápidas de equipaje")

                    Button {
                        isShowingNewItemSheet = true
                    } label: {
                        Label("Artículo", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                    }
                    .adaptiveGlassProminentButtonStyle()
                    .tint(trip.themeColor.color)
                }
            }

            if !allItems.isEmpty {
                ProgressView(value: packingProgress)
                    .tint(packedCount == allItems.count ? .green : trip.themeColor.color)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var filterBar: some View {
        Picker("Filtrar equipaje", selection: $selectedFilter) {
            ForEach(PackingFilter.allCases) { filter in
                Text(filter.rawValue).tag(filter)
            }
        }
        .pickerStyle(.segmented)
    }

    private var emptyStateCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "suitcase.rolling.fill")
                .font(.system(size: 38))
                .foregroundStyle(trip.themeColor.color.gradient)

            Text("Prepara tu equipaje sin olvidar nada")
                .font(.headline)
                .multilineTextAlignment(.center)

            Text("Agrega tus artículos manualmente o carga una lista base con un toque.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 10) {
                ForEach(PackingPreset.allCases) { preset in
                    Button {
                        applyPreset(preset)
                    } label: {
                        Label(preset.title, systemImage: preset.symbolName)
                            .font(.caption.weight(.semibold))
                    }
                    .adaptiveGlassButtonStyle()
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var filteredEmptyCard: some View {
        VStack(spacing: 8) {
            Image(systemName: selectedFilter == .pending ? "checkmark.seal.fill" : "suitcase")
                .font(.title)
                .foregroundStyle(selectedFilter == .pending ? .green : .secondary)

            Text(
                selectedFilter == .pending
                ? "¡Todo está empacado!"
                : "Todavía no has marcado artículos como listos"
            )
            .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var groupedList: some View {
        VStack(spacing: 16) {
            ForEach(groupedCategories, id: \.category) { group in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: group.category.symbolName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(group.category.tintColor)

                        Text(group.category.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Spacer()

                        let packedInCategory = group.items.filter { $0.isPacked }.count
                        Text("\(packedInCategory)/\(group.items.count)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 4)

                    VStack(spacing: 8) {
                        ForEach(group.items) { item in
                            packingRow(item)
                        }
                    }
                }
            }
        }
    }

    private func packingRow(_ item: PackingItem) -> some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.snappy) {
                    item.isPacked.toggle()
                }
            } label: {
                Image(systemName: item.isPacked ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.isPacked ? .green : .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isPacked ? "Marcar como pendiente" : "Marcar como empacado")

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.subheadline.weight(.medium))
                        .strikethrough(item.isPacked)
                        .foregroundStyle(item.isPacked ? .secondary : .primary)

                    if item.quantity > 1 {
                        Text("×\(item.quantity)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(item.category.tintColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(item.category.tintColor.opacity(0.14), in: Capsule())
                    }
                }

                if !item.notes.isEmpty {
                    Text(item.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Menu {
                Button {
                    itemToEdit = item
                } label: {
                    Label("Editar", systemImage: "pencil")
                }

                Button(role: .destructive) {
                    deleteItem(item)
                } label: {
                    Label("Eliminar", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contextMenu {
            Button {
                withAnimation(.snappy) {
                    item.isPacked.toggle()
                }
            } label: {
                Label(
                    item.isPacked ? "Marcar pendiente" : "Marcar empacado",
                    systemImage: item.isPacked ? "circle" : "checkmark.circle"
                )
            }

            Button {
                itemToEdit = item
            } label: {
                Label("Editar", systemImage: "pencil")
            }

            Button(role: .destructive) {
                deleteItem(item)
            } label: {
                Label("Eliminar", systemImage: "trash")
            }
        }
    }

    // MARK: - Acciones

    /// Inserta los artículos de una plantilla evitando duplicar nombres que ya estén en la maleta.
    private func applyPreset(_ preset: PackingPreset) {
        guard storeManager.isPro else {
            isShowingPaywall = true
            return
        }

        let existingNames = Set(
            trip.packingItemsList.map {
                $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            }
        )

        withAnimation(.snappy) {
            for suggestion in preset.suggestedItems {
                let normalized = suggestion.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                guard !existingNames.contains(normalized) else { continue }

                let newItem = PackingItem(
                    name: suggestion.name,
                    quantity: suggestion.quantity,
                    category: suggestion.category,
                    trip: trip
                )
                modelContext.insert(newItem)
                trip.addPackingItem(newItem)
            }
        }
    }

    private func resetPackedState() {
        withAnimation(.snappy) {
            for item in trip.packingItemsList {
                item.isPacked = false
            }
        }
    }

    private func deleteItem(_ item: PackingItem) {
        withAnimation {
            trip.removePackingItem(item)
            modelContext.delete(item)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Trip.self, PackingItem.self, configurations: config)

    let trip = Trip(
        title: "Escapada a CDMX",
        destination: "Ciudad de México, México",
        startDate: .now,
        endDate: Calendar.current.date(byAdding: .day, value: 4, to: .now) ?? .now,
        themeColor: .indigo
    )
    let item1 = PackingItem(name: "Pasaporte vigente", category: .documents, isPacked: true, trip: trip)
    let item2 = PackingItem(name: "Cargador USB-C", category: .electronics, isPacked: false, trip: trip)
    let item3 = PackingItem(name: "Camisetas", quantity: 4, category: .clothing, isPacked: false, trip: trip)

    container.mainContext.insert(trip)
    container.mainContext.insert(item1)
    container.mainContext.insert(item2)
    container.mainContext.insert(item3)
    trip.addPackingItem(item1)
    trip.addPackingItem(item2)
    trip.addPackingItem(item3)

    return ScrollView {
        TripPackingView(trip: trip)
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .environment(StoreManager())
    .modelContainer(container)
}
