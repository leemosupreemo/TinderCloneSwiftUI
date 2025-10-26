//
//  ContentView.swift
//  Nosh Town
//
//  Created by Neemaa Meskin on 10/26/25.
//

import TinderCloneSwiftUI
import os
import UIKit
import SwiftUI
import os
import UIKit

private let logger = Logger(subsystem: "com.noshtown.app", category: "ContentView")

struct ContentView: View {
    @State private var profiles: [ProfileCardModel] = []

    var body: some View {
        NavigationStack {
            List(profiles) { profile in
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(profile.name)
                            .font(.headline)
                        Spacer()
                        Text("Age: \(profile.age)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 16) {
                        ForEach(Array(profile.badgeImages.enumerated()), id: \.offset) { _, image in
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 48, height: 48)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            .listStyle(.plain)
            .navigationTitle("Nosh Town Profiles")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Reload") {
                        self.reloadProfiles()
                    }
                }
            }
            .onAppear {
                self.reloadProfiles()
            }
        }
    }

    private func reloadProfiles() {
        self.profiles = DemoProfileFactory.makeProfiles()
    @State private var profileDeck: [ProfileCardModel] = DemoProfiles.makeDeck()
    @State private var swipeHistory: [SwipeHistoryEntry] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    SwipeView(profiles: $profileDeck, onSwiped: handleSwipeResult)
                        .frame(height: 420)
                        .accessibilityIdentifier("profileSwipeView")

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Swipe History")
                            .font(.headline)

                        if swipeHistory.isEmpty {
                            Text("No swipes yet.")
                                .foregroundStyle(.secondary)
                        } else {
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

                    Button(action: reloadDeck) {
                        Label("Reload Deck", systemImage: "arrow.clockwise")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle("Discover")
        }
        .onAppear {
            logger.info("ContentView appeared with initial deck size \(profileDeck.count)")
        }
    }

    private func handleSwipeResult(_ profile: ProfileCardModel, _ didLike: Bool) {
        let entry = SwipeHistoryEntry(profileName: profile.name, didLike: didLike, timestamp: Date())
        swipeHistory.append(entry)

        let outcome = didLike ? "liked" : "disliked"
        logger.info("Recorded swipe for profile \(profile.name, privacy: .public) with outcome \(outcome, privacy: .public)")
    }

    private func reloadDeck() {
        profileDeck = DemoProfiles.makeDeck()
        swipeHistory.removeAll()
        logger.info("Reloaded profile deck with \(profileDeck.count) entries")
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
private struct SwipeHistoryEntry: Hashable {
    let profileName: String
    let didLike: Bool
    let timestamp: Date

    var profileDescription: String {
        let outcomeText = didLike ? "Liked" : "Disliked"
        return "\(outcomeText): \(profileName)"
    }
}

private enum DemoProfiles {
    static func makeDeck() -> [ProfileCardModel] {
        let fallbackImage = UIImage(systemName: "person.crop.circle") ?? UIImage()
        return [
            ProfileCardModel(userId: UUID().uuidString, name: "Alex", age: 28, pictures: [fallbackImage]),
            ProfileCardModel(userId: UUID().uuidString, name: "Jordan", age: 32, pictures: [fallbackImage]),
            ProfileCardModel(userId: UUID().uuidString, name: "Taylor", age: 25, pictures: [fallbackImage])
        ]
    }
}
