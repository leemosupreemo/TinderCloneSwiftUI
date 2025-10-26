//
//  ContentView.swift
//  Nosh Town
//
//  Created by Neemaa Meskin on 10/26/25.
//

import SwiftUI
import UIKit
import os

private let logger = Logger(subsystem: "com.noshtown.app", category: "ContentView")

struct ContentView: View {
    @State private var profiles: [ProfileCardModel] = DemoProfileFactory.makeProfiles()
    @State private var swipeHistory: [SwipeHistoryEntry] = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(profiles) { profile in
                    VStack(alignment: .leading, spacing: 12) {
                        headerView(for: profile)
                        badgesView(for: profile)
                        actionButtons(for: profile)
                    }
                    .padding(.vertical, 8)
                }

                if !swipeHistory.isEmpty {
                    Section("Swipe History") {
                        ForEach(swipeHistory, id: \.self) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.profileDescription)
                                    .font(.subheadline)
                                Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Nosh Town Profiles")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Reload") {
                        logger.info("Reload toolbar action triggered.")
                        reloadProfiles()
                    }
                }
            }
            .onAppear {
                logger.info("ContentView appeared with profile count \(profiles.count, privacy: .public).")
            }
        }
    }

    private func headerView(for profile: ProfileCardModel) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(profile.name)
                .font(.headline)
            Text("Age: \(profile.age)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func badgesView(for profile: ProfileCardModel) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(Array(profile.badgeImages.enumerated()), id: \.offset) { _, image in
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 48, height: 48)
                        .accessibilityLabel(Text("Badge icon"))
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func actionButtons(for profile: ProfileCardModel) -> some View {
        HStack(spacing: 16) {
            Button {
                handleSwipeResult(profile, didLike: false)
            } label: {
                Label("Dislike", systemImage: "xmark")
            }
            .buttonStyle(.bordered)

            Button {
                handleSwipeResult(profile, didLike: true)
            } label: {
                Label("Like", systemImage: "heart.fill")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func handleSwipeResult(_ profile: ProfileCardModel, didLike: Bool) {
        let entry = SwipeHistoryEntry(profileName: profile.name, didLike: didLike, timestamp: Date())
        swipeHistory.append(entry)

        let outcome = didLike ? "liked" : "disliked"
        logger.info("Recorded swipe for profile \(profile.name, privacy: .public) with outcome \(outcome, privacy: .public).")
    }

    private func reloadProfiles() {
        profiles = DemoProfileFactory.makeProfiles()
        swipeHistory.removeAll()
        logger.info("Reloaded profile list with \(profiles.count, privacy: .public) entries.")
    }
}

#Preview {
    ContentView()
}

struct ProfileCardModel: Identifiable {
    let id = UUID()
    let name: String
    let age: Int
    let accentColor: Color
    let badgeImages: [UIImage]
}

enum DemoProfileFactory {
    private static let logger = Logger(subsystem: "com.noshtown.app", category: "DemoProfileFactory")

    static func makeProfiles() -> [ProfileCardModel] {
        logger.info("Generating demo profile data.")

        let samples: [(name: String, age: Int, color: UIColor)] = [
            (name: "Morgan", age: 28, color: UIColor.systemTeal),
            (name: "Harper", age: 34, color: UIColor.systemPink),
            (name: "Dakota", age: 41, color: UIColor.systemIndigo)
        ]

        let symbols = [
            "person.crop.circle.fill",
            "flame.fill",
            "heart.circle.fill"
        ]

        let configuration = UIImage.SymbolConfiguration(pointSize: 48, weight: .medium)

        let profiles = samples.map { sample -> ProfileCardModel in
            logger.debug("Preparing profile assets for \(sample.name, privacy: .public).")

            let badgeImages = symbols.map { symbolName in
                makeSymbolImage(
                    named: symbolName,
                    configuration: configuration,
                    tintColor: sample.color
                )
            }

            return ProfileCardModel(
                name: sample.name,
                age: sample.age,
                accentColor: Color(sample.color),
                badgeImages: badgeImages
            )
        }

        logger.debug("Prepared demo profile count: \(profiles.count, privacy: .public).")
        logger.info("Finished generating demo profile data.")
        return profiles
    }

    private static func makeSymbolImage(
        named symbolName: String,
        configuration: UIImage.SymbolConfiguration,
        tintColor: UIColor
    ) -> UIImage {
        if let image = UIImage(systemName: symbolName, withConfiguration: configuration) {
            logger.debug("Applying tint to symbol asset for \(symbolName, privacy: .public).")
            return image.withTintColor(tintColor, renderingMode: .alwaysOriginal)
        }

        logger.error("Falling back to solid color badge rendering for \(symbolName, privacy: .public).")
        let badgeSize = CGSize(width: 48, height: 48)
        let renderer = UIGraphicsImageRenderer(size: badgeSize)
        return renderer.image { context in
            tintColor.setFill()
            context.fill(CGRect(origin: .zero, size: badgeSize))
        }
    }
}

struct SwipeHistoryEntry: Hashable {
    let profileName: String
    let didLike: Bool
    let timestamp: Date

    var profileDescription: String {
        let outcomeText = didLike ? "Liked" : "Disliked"
        return "\(outcomeText): \(profileName)"
    }
}
