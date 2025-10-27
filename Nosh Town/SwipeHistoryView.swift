//
//  SwipeHistoryView.swift
//  Nosh Town
//
//  Created by OpenAI on 2024-04-09.
//

import SwiftUI
import os

struct SwipeHistoryView: View {
    let entries: [SwipeHistoryEntry]

    private let logger = Logger(subsystem: "com.noshtown.app", category: "SwipeHistoryView")

    var body: some View {
        Group {
            if entries.isEmpty {
                emptyStateView
            } else {
                historyList
            }
        }
        .navigationTitle("Bookmarks")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            logger.info("SwipeHistoryView appeared with liked entry count \(entries.count, privacy: .public).")
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "bookmark.slash")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No liked swipes yet")
                .font(.headline)
            Text("Swipe right on a card to save it here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .background(Color(.systemGroupedBackground))
    }

    private var historyList: some View {
        List(entries) { entry in
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.profileDescription)
                    .font(.subheadline)
                Text(entry.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
        .listStyle(.insetGrouped)
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    SwipeHistoryView(entries: [
        SwipeHistoryEntry(profileName: "Jordan", didLike: true, timestamp: .now),
        SwipeHistoryEntry(profileName: "Quinn", didLike: true, timestamp: .now)
    ])
}
