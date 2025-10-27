//
//  FilterSettingsView.swift
//  Nosh Town
//

import SwiftUI
import os

struct FilterSettingsView: View {
    @Binding var filters: ContentFilters

    @Environment(\.dismiss) private var dismiss

    private let logger = Logger(subsystem: "com.noshtown.app", category: "FilterSettingsView")

    var body: some View {
        Form {
            distanceSection
            dishTypeSection
            availabilitySection
            ratingSection
        }
        .navigationTitle("Filters")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Reset") {
                    logger.info("Reset button tapped. Restoring default filter configuration.")
                    filters = ContentFilters()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    logger.info("Done button tapped. Dismissing filter settings view.")
                    dismiss()
                }
                .bold()
            }
        }
        .onAppear {
            logger.info("FilterSettingsView appeared with filters \(filters.logDescription, privacy: .public).")
        }
        .onDisappear {
            logger.info("FilterSettingsView dismissed with filters \(filters.logDescription, privacy: .public).")
        }
    }

    private var distanceSection: some View {
        Section("Distance") {
            VStack(alignment: .leading, spacing: 12) {
                Slider(
                    value: $filters.maxDistance,
                    in: ContentFilters.distanceRange,
                    step: 1
                ) {
                    Text("Maximum Distance")
                }
                .onChange(of: filters.maxDistance) { newValue in
                    logger.debug("Updated maximum distance filter to \(newValue, privacy: .public) miles.")
                }

                Text("Showing restaurants within \(Int(filters.maxDistance)) miles")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var dishTypeSection: some View {
        Section("Dish Types") {
            Menu {
                ForEach(DishCategory.allCases, id: \.self) { category in
                    let isSelected = filters.selectedCategories.contains(category)
                    Button {
                        toggleCategorySelection(for: category, currentlySelected: isSelected)
                    } label: {
                        HStack {
                            Text(category.displayName)
                            Spacer()
                            Image(systemName: "checkmark")
                                .opacity(isSelected ? 1 : 0)
                        }
                    }
                }

                if !filters.selectedCategories.isEmpty {
                    Divider()
                    Button(role: .destructive) {
                        clearSelectedCategories()
                    } label: {
                        Label("Clear Selection", systemImage: "trash")
                    }
                }
            } label: {
                HStack {
                    Label("Select Dish Types", systemImage: "fork.knife")
                    Spacer()
                    Text(selectedCategoriesDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
            }
            .accessibilityLabel(Text("Select dish types"))
            .accessibilityValue(Text(selectedCategoriesDescription))

            Text(dishTypeDetailText)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }

    private var availabilitySection: some View {
        Section("Availability") {
            Toggle(isOn: $filters.onlyShowOpen) {
                Label("Currently Open Only", systemImage: "clock")
            }
            .onChange(of: filters.onlyShowOpen) { newValue in
                logger.debug("Updated open-now filter to \(newValue, privacy: .public).")
            }
        }
    }

    private var ratingSection: some View {
        Section("Minimum Rating") {
            RatingFilterView(minimumRating: $filters.minimumRating, logger: logger)
            Text(ratingDetailText)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }

    private var selectedCategoriesDescription: String {
        if filters.selectedCategories.isEmpty {
            return "Any"
        }

        return filters.selectedCategories
            .map(\.displayName)
            .sorted()
            .joined(separator: ", ")
    }

    private var dishTypeDetailText: String {
        if filters.selectedCategories.isEmpty {
            return "All dish types will be shown."
        }

        return "Filtering for: \(selectedCategoriesDescription)."
    }

    private var ratingDetailText: String {
        if filters.minimumRating == 0 {
            return "Showing restaurants of any rating."
        }

        return "Showing restaurants rated at least \(filters.minimumRating) star(s)."
    }

    private func toggleCategorySelection(for category: DishCategory, currentlySelected: Bool) {
        if currentlySelected {
            filters.selectedCategories.remove(category)
            logger.debug("Removed category \(category.displayName, privacy: .public) from filter selection.")
        } else {
            filters.selectedCategories.insert(category)
            logger.debug("Added category \(category.displayName, privacy: .public) to filter selection.")
        }
    }

    private func clearSelectedCategories() {
        filters.selectedCategories.removeAll()
        logger.info("Cleared all selected dish categories.")
    }
}

private struct RatingFilterView: View {
    @Binding var minimumRating: Int

    let logger: Logger

    var body: some View {
        HStack(spacing: 12) {
            ForEach(1...ContentFilters.maximumRating, id: \.self) { star in
                Button {
                    toggleRating(for: star)
                } label: {
                    Image(systemName: imageName(for: star))
                        .foregroundStyle(star <= minimumRating ? Color.yellow : Color.secondary)
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Minimum \(star) star rating"))
                .accessibilityHint(Text("Double tap to set the minimum rating"))
            }

            if minimumRating > 0 {
                Button {
                    logger.info("Cleared minimum rating requirement from rating filter view.")
                    minimumRating = 0
                } label: {
                    Text("Clear")
                        .font(.footnote)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    private func toggleRating(for star: Int) {
        if minimumRating == star {
            logger.debug("Tapping star \(star, privacy: .public) deselected the minimum rating filter.")
            minimumRating = 0
        } else {
            logger.debug("Setting minimum rating filter to \(star, privacy: .public) star(s).")
            minimumRating = star
        }
    }

    private func imageName(for star: Int) -> String {
        star <= minimumRating ? "star.fill" : "star"
    }
}

#Preview {
    NavigationStack {
        FilterSettingsView(filters: .constant(ContentFilters()))
    }
}
