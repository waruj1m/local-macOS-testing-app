//
//  ContentDetailView.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ContentDetailView: View {
    @Bindable var item: ContentItem
    @ObservedObject var aiService: AIService
    @State private var showingSuggestions = false
    @State private var suggestions: [String] = []
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                headerSection
                
                // Content
                contentSection
                
                // AI Analysis Section
                aiAnalysisSection
                
                // Action Buttons
                actionButtonsSection
                
                // Suggestions Section
                if showingSuggestions && !suggestions.isEmpty {
                    suggestionsSection
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(item.title)
        .background(Color(NSColor.textBackgroundColor))
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.title)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                Spacer()
                if let sentiment = item.sentiment {
                    SentimentBadge(sentiment: sentiment)
                        .scaleEffect(1.2)
                }
            }
            
            HStack {
                Text("Created: \(item.timestamp, format: .dateTime)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                if let analysisDate = item.aiAnalysisDate {
                    HStack(spacing: 4) {
                        Image(systemName: "brain")
                            .font(.caption)
                        Text("Analyzed: \(analysisDate, format: .dateTime.month().day().hour().minute())")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.bottom, 8)
    }
    
    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Content")
                .font(.headline)
                .fontWeight(.semibold)
            
            Text(item.content)
                .font(.body)
                .lineSpacing(4)
                .textSelection(.enabled)
                .padding(16)
                .background(Color(NSColor.controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    private var aiAnalysisSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("AI Analysis")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if aiService.isProcessing {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }
            
            if let summary = item.summary {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Summary", systemImage: "text.badge.checkmark")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.blue)
                    
                    Text(summary)
                        .font(.body)
                        .lineSpacing(2)
                        .textSelection(.enabled)
                        .padding(12)
                        .background(Color.blue.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            
            if let error = aiService.lastError {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Error", systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.red)
                    
                    Text(error)
                        .font(.caption)
                        .padding(12)
                        .background(Color.red.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }
    
    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button(action: analyzeContent) {
                    Label("Analyze with AI", systemImage: "brain")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(aiService.isProcessing)
                
                Button(action: loadSuggestions) {
                    Label("Get Suggestions", systemImage: "lightbulb")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(aiService.isProcessing)
            }
            
            HStack(spacing: 12) {
                Button(action: shareContent) {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                
                Button(action: exportContent) {
                    Label("Export", systemImage: "doc.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }
    
    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("AI Suggestions", systemImage: "lightbulb.max")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(.orange)
            
            ForEach(Array(suggestions.enumerated()), id: \.offset) { index, suggestion in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(.orange)
                        .frame(width: 20, height: 20)
                        .background(Color.orange.opacity(0.15))
                        .clipShape(Circle())
                    
                    Text(suggestion)
                        .font(.body)
                        .lineSpacing(2)
                }
                .padding(12)
                .background(Color.orange.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
    
    // MARK: - Actions
    
    private func analyzeContent() {
        Task {
            await aiService.analyzeContentItem(item)
        }
    }
    
    private func loadSuggestions() {
        Task {
            let newSuggestions = await aiService.generateSuggestions(item.content)
            await MainActor.run {
                suggestions = newSuggestions
                showingSuggestions = true
            }
        }
    }
    
    private func shareContent() {
        let text = """
        \(item.title)
        
        \(item.content)
        
        \(item.summary.map { "Summary: \($0)" } ?? "")
        \(item.sentiment.map { "Sentiment: \($0.capitalized)" } ?? "")
        """
        
        let activityViewController = NSSharingServicePicker(items: [text])
        if let window = NSApplication.shared.keyWindow {
            activityViewController.show(relativeTo: .zero, of: window.contentView!, preferredEdge: .minY)
        }
    }
    
    private func exportContent() {
        let text = """
        Title: \(item.title)
        Created: \(item.timestamp.formatted())
        
        Content:
        \(item.content)
        
        AI Analysis:
        Summary: \(item.summary ?? "Not available")
        Sentiment: \(item.sentiment?.capitalized ?? "Not available")
        Analysis Date: \(item.aiAnalysisDate?.formatted() ?? "Not available")
        """
        
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.plainText]
        savePanel.nameFieldStringValue = "\(item.title).txt"
        
        if savePanel.runModal() == .OK {
            if let url = savePanel.url {
                try? text.write(to: url, atomically: true, encoding: .utf8)
            }
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: ContentItem.self, configurations: config)
    
    let sampleItem = ContentItem(
        title: "Sample Article",
        content: "This is a sample article about the amazing capabilities of artificial intelligence in modern applications. AI has revolutionized how we interact with technology and process information."
    )
    sampleItem.summary = "An article about AI's impact on technology and information processing."
    sampleItem.sentiment = "positive"
    sampleItem.aiAnalysisDate = Date()
    
    return ContentDetailView(item: sampleItem, aiService: AIService())
        .modelContainer(container)
}
