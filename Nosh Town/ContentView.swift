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

private let logger = Logger(subsystem: "com.noshtown.app", category: "ContentView")

struct ContentView: View {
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
