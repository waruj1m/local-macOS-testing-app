//
//  AppleIntelligenceIntegration.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import Foundation
import AppIntents
import SwiftUI
import Combine

// MARK: - App Intents for Apple Intelligence Integration

struct AnalyzeTextIntent: AppIntent {
    static let title: LocalizedStringResource = "Analyze Text with AI"
    static let description = IntentDescription("Analyze text content using Apple Foundation AI models")
    
    @Parameter(title: "Text to Analyze")
    var textContent: String
    
    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let aiService = AIService()
        
        guard let summary = await aiService.summarizeText(textContent) else {
            return .result(dialog: "Sorry, I couldn't analyze the text.")
        }
        
        guard let sentiment = await aiService.analyzeSentiment(textContent) else {
            return .result(dialog: "I was able to summarize the text: \(summary)")
        }
        
        return .result(dialog: "Text Analysis Complete:\n\nSummary: \(summary)\n\nSentiment: \(sentiment.capitalized)")
    }
}

struct GetContentSuggestionsIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Content Suggestions"
    static let description = IntentDescription("Get AI-powered suggestions to improve your content")
    
    @Parameter(title: "Content to Improve")
    var content: String
    
    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let aiService = AIService()
        let suggestions = await aiService.generateSuggestions(content)
        
        if suggestions.isEmpty {
            return .result(dialog: "I couldn't generate suggestions for this content.")
        }
        
        let formattedSuggestions = suggestions.enumerated().map { index, suggestion in
            "\(index + 1). \(suggestion)"
        }.joined(separator: "\n")
        
        return .result(dialog: "Here are some suggestions to improve your content:\n\n\(formattedSuggestions)")
    }
}

// MARK: - App Shortcuts Provider

struct AIContentAssistantShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        return [
            AppShortcut(
                intent: AnalyzeTextIntent(),
                phrases: [
                    "Analyze text with \(.applicationName)",
                    "Get text analysis from \(.applicationName)",
                    "Summarize content with \(.applicationName)"
                ],
                shortTitle: "Analyze Text",
                systemImageName: "text.badge.checkmark"
            ),
            AppShortcut(
                intent: GetContentSuggestionsIntent(),
                phrases: [
                    "Get content suggestions from \(.applicationName)",
                    "Improve my content with \(.applicationName)",
                    "Get writing suggestions from \(.applicationName)"
                ],
                shortTitle: "Get Suggestions",
                systemImageName: "lightbulb"
            )
        ]
    }
}

// MARK: - System Integration Extensions

extension ContentItem {
    /// Provides content for system-wide search and Spotlight
    var spotlightAttributes: [String: Any] {
        var attributes: [String: Any] = [
            "title": title,
            "contentDescription": content,
            "contentCreationDate": timestamp,
            "contentType": "com.polyphasicdevs.llm-test-app.content-item"
        ]
        
        if let summary = summary {
            attributes["summary"] = summary
        }
        
        if let sentiment = sentiment {
            attributes["sentiment"] = sentiment
        }
        
        return attributes
    }
}

// MARK: - Live Text Integration

@MainActor
class LiveTextProcessor: ObservableObject {
    @Published var extractedText: String = ""
    @Published var isProcessing = false
    
    func processLiveText(from image: NSImage) async {
        isProcessing = true
        defer { isProcessing = false }
        
        // Use the actual Live Text API available in macOS Tahoe
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return
        }
        
        // Implementation would use the real Live Text API
        // This is a placeholder for the actual implementation
        extractedText = "Live Text integration would extract text from the image here"
    }
}

// MARK: - Writing Tools Integration

struct WritingToolsView: View {
    @State private var originalText: String = ""
    @State private var improvedText: String = ""
    @StateObject private var aiService = AIService()
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Writing Tools")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            HStack(alignment: .top, spacing: 20) {
                VStack(alignment: .leading) {
                    Text("Original")
                        .font(.headline)
                    TextEditor(text: $originalText)
                        .frame(minHeight: 200)
                        .border(Color.gray.opacity(0.3))
                }
                
                VStack(alignment: .leading) {
                    Text("AI Enhanced")
                        .font(.headline)
                    TextEditor(text: $improvedText)
                        .frame(minHeight: 200)
                        .border(Color.blue.opacity(0.3))
                }
            }
            
            Button("Enhance with Apple Intelligence") {
                Task {
                    let suggestions = await aiService.generateSuggestions(originalText)
                    improvedText = suggestions.first ?? "No improvements suggested"
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(originalText.isEmpty || aiService.isProcessing)
        }
        .padding()
    }
}

// MARK: - Visual Intelligence Integration

extension VisualIntelligenceView {
    /// Integrates with system-wide Visual Intelligence features
    func integrateWithSystemVisualIntelligence() {
        // This would integrate with the actual Visual Intelligence API
        // Available in macOS Tahoe for system-wide image analysis
    }
}
