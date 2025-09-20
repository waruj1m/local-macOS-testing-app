import Foundation
import FoundationModels
import Combine

// MARK: - Chat Message Model

struct ChatMessage: Identifiable, Codable {
    let id = UUID()
    let content: String
    let isUser: Bool
    let timestamp: Date
    let toolCalls: [ToolCall]?
    
    init(content: String, isUser: Bool, timestamp: Date = Date(), toolCalls: [ToolCall]? = nil) {
        self.content = content
        self.isUser = isUser
        self.timestamp = timestamp
        self.toolCalls = toolCalls
    }
}

struct ToolCall: Identifiable, Codable {
    let id = UUID()
    let toolName: String
    let arguments: [String: String]
    let result: String?
    
    init(toolName: String, arguments: [String: String], result: String? = nil) {
        self.toolName = toolName
        self.arguments = arguments
        self.result = result
    }
}

@MainActor
class AIService: ObservableObject {
    @Published var isProcessing = false
    @Published var lastError: String?
    @Published var modelAvailable: Bool = false
    @Published var chatMessages: [ChatMessage] = []

    private var assistantSession: LanguageModelSession?
    private var summarizationSession: LanguageModelSession?
    private var sentimentSession: LanguageModelSession?
    private let toolRegistry = ToolRegistry()

    init() {
        let model = SystemLanguageModel.default
        switch model.availability {
        case .available:
            modelAvailable = true
            setupSessions(with: model)
        default:
            modelAvailable = false
            lastError = "Apple Intelligence is not available on this device."
        }
    }
    
    private func setupSessions(with model: SystemLanguageModel) {
        // Main assistant session with tool support
        assistantSession = LanguageModelSession(
            model: model,
            instructions: """
            You are an intelligent AI assistant running locally on macOS. You have access to various tools that can help you assist the user with tasks like file operations, text analysis, calculations, system information, and note-taking.

            When the user asks for something that requires using a tool, respond with a tool call in the following JSON format:
            ```json
            {
                "tool_call": {
                    "tool_name": "tool_name",
                    "arguments": {
                        "parameter1": "value1",
                        "parameter2": "value2"
                    }
                }
            }
            ```

            Available tools:
            \(toolRegistry.getToolsJSON())

            Always be helpful, accurate, and provide clear explanations of what you're doing. If a tool call fails, explain what went wrong and suggest alternatives.
            """
        )
        
        // Summarization session with summarization-style guidance
        summarizationSession = LanguageModelSession(
            model: model,
            instructions: "You are a helpful assistant that provides concise summaries of supplied text. Keep summaries clear, brief, and informative."
        )
        
        // Sentiment session with sentiment-style guidance
        sentimentSession = LanguageModelSession(
            model: model,
            instructions: "Analyze the emotional sentiment of text. Respond ONLY with one word: positive, negative, or neutral."
        )
    }

    /// Generates a summary of the provided text using Apple's Foundation Models
    func summarizeText(_ text: String) async -> String? {
        guard let summarizationSession else { lastError = "Model unavailable."; return nil }
        guard !text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty else { return nil }
        isProcessing = true
        lastError = nil
        defer { isProcessing = false }
        do {
            let prompt = "Please provide a concise summary of the following text:\n\n\(text)"
            let options = GenerationOptions(temperature: 0.7)
            let response = try await summarizationSession.respond(to: prompt, options: options)
            return response.content.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        } catch {
            lastError = "Failed to generate summary: \(error.localizedDescription)"
            return nil
        }
    }

    /// Analyzes the sentiment of the provided text
    func analyzeSentiment(_ text: String) async -> String? {
        guard let sentimentSession else { lastError = "Model unavailable."; return nil }
        guard !text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty else { return nil }
        isProcessing = true
        lastError = nil
        defer { isProcessing = false }
        do {
            let prompt = "Analyze the sentiment of this text and respond with only one word (positive, negative, or neutral):\n\n\(text)"
            let options = GenerationOptions(temperature: 0.3)
            let response = try await sentimentSession.respond(to: prompt, options: options)
            return response.content.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased()
        } catch {
            lastError = "Failed to analyze sentiment: \(error.localizedDescription)"
            return nil
        }
    }

    /// Generates intelligent suggestions for improving the text
    func generateSuggestions(_ text: String) async -> [String] {
        guard let summarizationSession else { lastError = "Model unavailable."; return [] }
        guard !text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty else { return [] }
        isProcessing = true
        lastError = nil
        defer { isProcessing = false }
        do {
            let prompt = """
            Please provide 3 brief suggestions to improve this text. Return only the suggestions, one per line:\n\n\(text)
            """
            let options = GenerationOptions(temperature: 0.7)
            let response = try await summarizationSession.respond(to: prompt, options: options)
            return response.content.components(separatedBy: CharacterSet.newlines)
                .map { $0.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        } catch {
            lastError = "Failed to generate suggestions: \(error.localizedDescription)"
            return []
        }
    }

    /// Performs comprehensive AI analysis on a content item
    func analyzeContentItem(_ item: ContentItem) async {
        let summary = await summarizeText(item.content)
        let sentiment = await analyzeSentiment(item.content)
        // Update the item with AI analysis results
        item.summary = summary
        item.sentiment = sentiment
        item.aiAnalysisDate = Date()
    }
    
    // MARK: - Chat Assistant Methods
    
    /// Sends a message to the AI assistant and processes tool calls
    func sendMessage(_ message: String) async {
        guard let assistantSession else {
            lastError = "Assistant session not available"
            return
        }
        
        // Add user message
        let userMessage = ChatMessage(content: message, isUser: true)
        chatMessages.append(userMessage)
        
        isProcessing = true
        lastError = nil
        defer { isProcessing = false }
        
        do {
            let options = GenerationOptions(temperature: 0.7)
            let response = try await assistantSession.respond(to: message, options: options)
            
            // Check if response contains tool calls
            if let toolCall = extractToolCall(from: response.content) {
                await processToolCall(toolCall, originalResponse: response.content)
            } else {
                // Regular assistant response
                let assistantMessage = ChatMessage(content: response.content, isUser: false)
                chatMessages.append(assistantMessage)
            }
            
        } catch {
            lastError = "Failed to get response: \(error.localizedDescription)"
            let errorMessage = ChatMessage(content: "I apologize, but I encountered an error processing your request.", isUser: false)
            chatMessages.append(errorMessage)
        }
    }
    
    /// Extracts tool call information from AI response
    private func extractToolCall(from response: String) -> ToolCall? {
        // Look for JSON tool call in the response
        guard let jsonStart = response.range(of: "```json"),
              let jsonEnd = response.range(of: "```", range: jsonStart.upperBound..<response.endIndex) else {
            return nil
        }
        
        let jsonString = String(response[jsonStart.upperBound..<jsonEnd.lowerBound])
        
        guard let jsonData = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
              let toolCallData = json["tool_call"] as? [String: Any],
              let toolName = toolCallData["tool_name"] as? String,
              let arguments = toolCallData["arguments"] as? [String: String] else {
            return nil
        }
        
        return ToolCall(toolName: toolName, arguments: arguments)
    }
    
    /// Processes a tool call and handles the result
    private func processToolCall(_ toolCall: ToolCall, originalResponse: String) async {
        guard let tool = toolRegistry.getTool(named: toolCall.toolName) else {
            let errorMessage = ChatMessage(content: "Tool '\(toolCall.toolName)' not found.", isUser: false)
            chatMessages.append(errorMessage)
            return
        }
        
        do {
            // Convert String arguments to Any for tool execution
            let anyArguments = toolCall.arguments.mapValues { $0 as Any }
            let result = try await tool.execute(with: anyArguments)
            
            // Create tool call with result
            let completedToolCall = ToolCall(
                toolName: toolCall.toolName,
                arguments: toolCall.arguments,
                result: result.message
            )
            
            // Create response message
            var responseContent = originalResponse
            if let jsonStart = responseContent.range(of: "```json"),
               let jsonEnd = responseContent.range(of: "```", range: jsonStart.upperBound..<responseContent.endIndex) {
                responseContent.removeSubrange(jsonStart.lowerBound...jsonEnd.upperBound)
            }
            
            if result.success {
                if let data = result.data {
                    responseContent += "\n\nTool Result: \(data)"
                } else {
                    responseContent += "\n\n✅ \(result.message)"
                }
            } else {
                responseContent += "\n\n❌ \(result.message)"
            }
            
            let assistantMessage = ChatMessage(
                content: responseContent.trimmingCharacters(in: .whitespacesAndNewlines),
                isUser: false,
                toolCalls: [completedToolCall]
            )
            chatMessages.append(assistantMessage)
            
        } catch {
            let errorMessage = ChatMessage(
                content: "Failed to execute tool '\(toolCall.toolName)': \(error.localizedDescription)",
                isUser: false
            )
            chatMessages.append(errorMessage)
        }
    }
    
    /// Clears the chat history
    func clearChat() {
        chatMessages.removeAll()
    }
    
    /// Gets available tool names for display
    func getAvailableTools() -> [String] {
        return toolRegistry.getToolNames()
    }
}
