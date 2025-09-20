//
//  LLM_Test_AppApp.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import SwiftUI
import SwiftData
import AppIntents

@main
struct LLM_Test_AppApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ContentItem.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1000, height: 700)
    }
    
    init() {
        // Register App Intents for Apple Intelligence integration
        AIContentAssistantShortcutsProvider.updateAppShortcutParameters()
    }
}
