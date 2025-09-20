//
//  ContentView.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import SwiftUI
import SwiftData
import EventKit

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ContentItem.timestamp, order: .reverse) private var items: [ContentItem]
    @StateObject private var aiService = AIService()
    @StateObject private var remindersService = RemindersService()
    @State private var selectedItem: ContentItem?
    @State private var showingAddSheet = false
    
    var body: some View {
        TabView {
            // AI Assistant Chat Tab (Primary)
            ChatView()
                .tabItem {
                    Label("AI Assistant", systemImage: "brain.head.profile")
                }
            
            // Content Analysis Tab
            NavigationSplitView {
                // Sidebar with content list
                VStack(alignment: .leading, spacing: 0) {
                    // Header
                    HStack {
                        Text("Content Library")
                            .font(.headline)
                            .fontWeight(.semibold)
                        Spacer()
                        Button(action: { showingAddSheet = true }) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                                .symbolRenderingMode(.hierarchical)
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    
                    Divider()
                    
                    // Content list
                    List(items, selection: $selectedItem) { item in
                        ContentItemRow(item: item, aiService: aiService)
                            .tag(item)
                    }
                    .listStyle(.sidebar)
                }
                .navigationSplitViewColumnWidth(min: 280, ideal: 320)
            } detail: {
                // Detail view
                if let selectedItem = selectedItem {
                    ContentDetailView(item: selectedItem, aiService: aiService)
                } else {
                    ContentPlaceholderView()
                }
            }
            .tabItem {
                Label("Content Library", systemImage: "text.badge.checkmark")
            }
            
            // Visual Intelligence Tab
            NavigationStack {
                VisualIntelligenceView()
                    .navigationTitle("Visual Intelligence")
            }
            .tabItem {
                Label("Visual Intelligence", systemImage: "eye.circle")
            }
            
            // Reminders Tab
            NavigationStack {
                RemindersView(remindersService: remindersService)
                    .navigationTitle("Reminders")
            }
            .tabItem {
                Label("Reminders", systemImage: "checklist")
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddContentView { title, content in
                addContentItem(title: title, content: content)
            }
        }
    }
    
    private func addContentItem(title: String, content: String) {
        withAnimation {
            let newItem = ContentItem(title: title, content: content)
            modelContext.insert(newItem)
            selectedItem = newItem
        }
    }
}

struct ContentItemRow: View {
    let item: ContentItem
    @ObservedObject var aiService: AIService
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                if item.aiAnalysisDate != nil {
                    Image(systemName: "brain")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Text(item.content)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            
            HStack {
                Text(item.timestamp, format: .dateTime.month().day().hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                
                Spacer()
                
                if let sentiment = item.sentiment {
                    SentimentBadge(sentiment: sentiment)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

struct ContentPlaceholderView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: 64))
                .foregroundStyle(.blue)
            
            VStack(spacing: 8) {
                Text("Content Library")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Select a content item to analyze or add new content to get started")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            VStack(spacing: 12) {
                Text("Available Analysis:")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 8) {
                    FeatureRow(icon: "text.badge.checkmark", title: "Text Summarization", description: "Generate concise summaries")
                    FeatureRow(icon: "heart.text.square", title: "Sentiment Analysis", description: "Analyze emotional tone")
                    FeatureRow(icon: "lightbulb", title: "Smart Suggestions", description: "Get improvement recommendations")
                }
            }
            
            VStack(spacing: 8) {
                Text("💡 Tip")
                    .font(.headline)
                    .foregroundStyle(.blue)
                
                Text("Try the new AI Assistant tab for conversational AI with advanced tool capabilities!")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
            .padding(.top, 20)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.3))
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct SentimentBadge: View {
    let sentiment: String
    
    private var badgeColor: Color {
        switch sentiment.lowercased() {
        case "positive": return .green
        case "negative": return .red
        default: return .blue
        }
    }
    
    private var badgeIcon: String {
        switch sentiment.lowercased() {
        case "positive": return "face.smiling"
        case "negative": return "face.dashed"
        default: return "face.neutral"
        }
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: badgeIcon)
                .font(.caption2)
            Text(sentiment.capitalized)
                .font(.caption2)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(badgeColor.opacity(0.15))
        .foregroundStyle(badgeColor)
        .clipShape(Capsule())
    }
}

struct RemindersView: View {
    @ObservedObject var remindersService: RemindersService
    @State private var showingAddSheet = false
    
    var body: some View {
        VStack {
            if !remindersService.accessGranted {
                VStack(spacing: 20) {
                    Image(systemName: "checklist")
                        .font(.system(size: 64))
                        .foregroundStyle(.blue)
                    
                    Text("Reminders Access Required")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("This app needs access to your reminders to display and manage them.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                    
                    Button("Request Access") {
                        remindersService.requestAccess()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                List {
                    ForEach(remindersService.reminders, id: \.calendarItemIdentifier) { reminder in
                        HStack {
                            Button(action: {
                                remindersService.completeReminder(reminder)
                            }) {
                                Image(systemName: reminder.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(reminder.isCompleted ? .green : .gray)
                            }
                            .buttonStyle(.plain)
                            
                            VStack(alignment: .leading) {
                                Text(reminder.title ?? "Untitled")
                                    .strikethrough(reminder.isCompleted)
                                    .foregroundStyle(reminder.isCompleted ? .secondary : .primary)
                                
                                if let notes = reminder.notes, !notes.isEmpty {
                                    Text(notes)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            
                            Spacer()
                            
                            if let dueDate = reminder.dueDateComponents?.date {
                                Text(dueDate, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", role: .destructive) {
                                remindersService.deleteReminder(reminder)
                            }
                        }
                    }
                }
                
                Button("Add Reminder") {
                    showingAddSheet = true
                }
                .buttonStyle(.borderedProminent)
                .padding()
            }
            
            if let error = remindersService.error {
                Text("Error: \(error)")
                    .foregroundStyle(.red)
                    .padding()
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddReminderView(remindersService: remindersService)
        }
    }
}

struct AddReminderView: View {
    @ObservedObject var remindersService: RemindersService
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var notes = ""
    @State private var hasDueDate = false
    @State private var dueDate = Date()
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Reminder title", text: $title)
                    TextField("Notes (optional)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section {
                    Toggle("Set due date", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("Due date", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
                    }
                }
            }
            .navigationTitle("New Reminder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        remindersService.addReminder(
                            title: title,
                            notes: notes.isEmpty ? nil : notes,
                            due: hasDueDate ? dueDate : nil
                        )
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: ContentItem.self, inMemory: true)
}
