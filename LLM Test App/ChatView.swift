//
//  ChatView.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import SwiftUI

struct ChatView: View {
    @StateObject private var aiService = AIService()
    @State private var messageText = ""
    @State private var showingToolsPanel = false
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Chat Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            if aiService.chatMessages.isEmpty {
                                EmptyStateView()
                                    .padding(.top, 50)
                            } else {
                                ForEach(aiService.chatMessages) { message in
                                    ChatMessageView(message: message)
                                        .id(message.id)
                                }
                            }
                            
                            if aiService.isProcessing {
                                TypingIndicatorView()
                                    .id("typing")
                            }
                        }
                        .padding()
                    }
                    .onChange(of: aiService.chatMessages.count) { _ in
                        withAnimation(.easeOut(duration: 0.3)) {
                            if aiService.isProcessing {
                                proxy.scrollTo("typing", anchor: .bottom)
                            } else if let lastMessage = aiService.chatMessages.last {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }
                
                Divider()
                
                // Input Area
                VStack(spacing: 8) {
                    if let error = aiService.lastError {
                        ErrorBanner(message: error)
                    }
                    
                    HStack(spacing: 12) {
                        // Tools button
                        Button(action: { showingToolsPanel.toggle() }) {
                            Image(systemName: "wrench.and.screwdriver")
                                .font(.title2)
                                .foregroundStyle(showingToolsPanel ? .blue : .secondary)
                        }
                        .buttonStyle(.borderless)
                        
                        // Message input
                        HStack {
                            TextField("Ask me anything...", text: $messageText, axis: .vertical)
                                .textFieldStyle(.plain)
                                .focused($isTextFieldFocused)
                                .onSubmit {
                                    sendMessage()
                                }
                            
                            if !messageText.isEmpty {
                                Button(action: sendMessage) {
                                    Image(systemName: "arrow.up.circle.fill")
                                        .font(.title2)
                                        .foregroundStyle(.blue)
                                }
                                .buttonStyle(.borderless)
                                .disabled(aiService.isProcessing)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(NSColor.controlBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        
                        // Clear chat button
                        Button(action: { aiService.clearChat() }) {
                            Image(systemName: "trash")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.borderless)
                        .disabled(aiService.chatMessages.isEmpty)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                .background(Color(NSColor.windowBackgroundColor))
                
                // Tools Panel
                if showingToolsPanel {
                    ToolsPanelView(aiService: aiService)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationTitle("AI Assistant")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    HStack {
                        if !aiService.modelAvailable {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundStyle(.orange)
                        } else {
                            Image(systemName: "brain.head.profile")
                                .foregroundStyle(.blue)
                        }
                        
                        Text(aiService.modelAvailable ? "Apple Intelligence" : "Unavailable")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onAppear {
            isTextFieldFocused = true
        }
    }
    
    private func sendMessage() {
        guard !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        let message = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        messageText = ""
        
        Task {
            await aiService.sendMessage(message)
        }
    }
}

// MARK: - Chat Message View

struct ChatMessageView: View {
    let message: ChatMessage
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if message.isUser {
                Spacer(minLength: 50)
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(message.content)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    
                    Text(message.timestamp, format: .dateTime.hour().minute())
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "brain.head.profile")
                            .font(.title2)
                            .foregroundStyle(.blue)
                            .frame(width: 24, height: 24)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text(message.content)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Color(NSColor.controlBackgroundColor))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            
                            if let toolCalls = message.toolCalls, !toolCalls.isEmpty {
                                ForEach(toolCalls) { toolCall in
                                    ToolCallView(toolCall: toolCall)
                                }
                            }
                        }
                    }
                    
                    Text(message.timestamp, format: .dateTime.hour().minute())
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 32)
                }
                
                Spacer(minLength: 50)
            }
        }
    }
}

// MARK: - Tool Call View

struct ToolCallView: View {
    let toolCall: ToolCall
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(action: { isExpanded.toggle() }) {
                HStack {
                    Image(systemName: "wrench.and.screwdriver")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    
                    Text("Used: \(toolCall.toolName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 4) {
                    if !toolCall.arguments.isEmpty {
                        Text("Arguments:")
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundStyle(.secondary)
                        
                        ForEach(Array(toolCall.arguments.keys), id: \.self) { key in
                            Text("• \(key): \(toolCall.arguments[key] ?? "")")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    
                    if let result = toolCall.result {
                        Text("Result:")
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundStyle(.secondary)
                        
                        Text(result)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.leading, 16)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.blue.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Empty State View

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 64))
                .foregroundStyle(.blue)
            
            VStack(spacing: 8) {
                Text("AI Assistant")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("I'm your local AI assistant powered by Apple Intelligence. I can help you with:")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                CapabilityCard(icon: "doc.text", title: "File Operations", description: "Read, write, and manage files")
                CapabilityCard(icon: "text.badge.checkmark", title: "Text Analysis", description: "Summarize and analyze content")
                CapabilityCard(icon: "info.circle", title: "System Info", description: "Get device and system information")
                CapabilityCard(icon: "function", title: "Calculations", description: "Perform mathematical calculations")
                CapabilityCard(icon: "note.text", title: "Notes", description: "Create and manage simple notes")
                CapabilityCard(icon: "calendar", title: "Date & Time", description: "Work with dates and times")
            }
        }
        .padding(40)
        .frame(maxWidth: 500)
    }
}

struct CapabilityCard: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
            
            Text(title)
                .font(.headline)
                .fontWeight(.medium)
            
            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Typing Indicator

struct TypingIndicatorView: View {
    @State private var dotCount = 0
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "brain.head.profile")
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 24, height: 24)
            
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(.secondary)
                        .frame(width: 6, height: 6)
                        .opacity(dotCount > index ? 1.0 : 0.3)
                        .animation(.easeInOut(duration: 0.6).repeatForever(), value: dotCount)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color(NSColor.controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            
            Spacer(minLength: 50)
        }
        .onAppear {
            startAnimation()
        }
    }
    
    private func startAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { _ in
            dotCount = (dotCount + 1) % 4
        }
    }
}

// MARK: - Error Banner

struct ErrorBanner: View {
    let message: String
    
    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(.orange)
            
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal)
    }
}

// MARK: - Tools Panel

struct ToolsPanelView: View {
    @ObservedObject var aiService: AIService
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "wrench.and.screwdriver")
                    .foregroundStyle(.blue)
                Text("Available Tools")
                    .font(.headline)
                    .fontWeight(.medium)
                Spacer()
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                ForEach(aiService.getAvailableTools(), id: \.self) { toolName in
                    ToolChip(name: toolName)
                }
            }
            
            Text("The AI assistant can automatically use these tools when needed to help you with various tasks.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
    }
}

struct ToolChip: View {
    let name: String
    
    var body: some View {
        Text(name.replacingOccurrences(of: "_", with: " ").capitalized)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.blue.opacity(0.1))
            .foregroundStyle(.blue)
            .clipShape(Capsule())
    }
}

#Preview {
    ChatView()
}
