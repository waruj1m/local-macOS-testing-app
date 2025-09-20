//
//  ToolProtocol.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import Foundation
import FoundationModels
import Combine
import EventKit

// MARK: - Tool Protocol Definition

/// Base protocol for all AI assistant tools
protocol AssistantTool {
    var name: String { get }
    var description: String { get }
    var parameters: [ToolParameter] { get }
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult
}

/// Parameter definition for tools
struct ToolParameter {
    let name: String
    let type: ParameterType
    let description: String
    let required: Bool
    let defaultValue: Any?
    
    init(name: String, type: ParameterType, description: String, required: Bool = true, defaultValue: Any? = nil) {
        self.name = name
        self.type = type
        self.description = description
        self.required = required
        self.defaultValue = defaultValue
    }
}

enum ParameterType: String, CaseIterable {
    case string = "string"
    case integer = "integer"
    case boolean = "boolean"
    case array = "array"
    case object = "object"
}

/// Result returned by tool execution
struct ToolResult {
    let success: Bool
    let data: Any?
    let message: String
    let metadata: [String: Any]?
    
    init(success: Bool, data: Any? = nil, message: String, metadata: [String: Any]? = nil) {
        self.success = success
        self.data = data
        self.message = message
        self.metadata = metadata
    }
}

// MARK: - Tool Registry

@MainActor
class ToolRegistry: ObservableObject {
    @Published private(set) var availableTools: [String: AssistantTool] = [:]
    
    init() {
        registerDefaultTools()
    }
    
    private func registerDefaultTools() {
        registerTool(FileOperationsTool())
        registerTool(TextAnalysisTool())
        registerTool(SystemInfoTool())
        registerTool(CalculatorTool())
        registerTool(DateTimeTool())
        registerTool(NotesTool())
        registerTool(RemindersTool())
    }
    
    func registerTool(_ tool: AssistantTool) {
        availableTools[tool.name] = tool
    }
    
    func getTool(named name: String) -> AssistantTool? {
        return availableTools[name]
    }
    
    func getToolNames() -> [String] {
        return Array(availableTools.keys).sorted()
    }
    
    func getToolsJSON() -> String {
        let toolsData = availableTools.values.map { tool in
            [
                "name": tool.name,
                "description": tool.description,
                "parameters": tool.parameters.map { param in
                    [
                        "name": param.name,
                        "type": param.type.rawValue,
                        "description": param.description,
                        "required": param.required
                    ]
                }
            ]
        }
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: toolsData, options: .prettyPrinted),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            return "[]"
        }
        
        return jsonString
    }
}

// MARK: - Tool Implementations

// File Operations Tool
class FileOperationsTool: AssistantTool {
    let name = "file_operations"
    let description = "Read, write, and manage files on the local system"
    let parameters = [
        ToolParameter(name: "operation", type: .string, description: "Operation to perform: read, write, list, delete"),
        ToolParameter(name: "path", type: .string, description: "File or directory path"),
        ToolParameter(name: "content", type: .string, description: "Content to write (for write operations)", required: false)
    ]
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult {
        guard let operation = arguments["operation"] as? String,
              let path = arguments["path"] as? String else {
            return ToolResult(success: false, message: "Missing required parameters: operation and path")
        }
        
        let fileManager = FileManager.default
        let url = URL(fileURLWithPath: path)
        
        switch operation.lowercased() {
        case "read":
            do {
                let content = try String(contentsOf: url, encoding: .utf8)
                return ToolResult(success: true, data: content, message: "File read successfully")
            } catch {
                return ToolResult(success: false, message: "Failed to read file: \(error.localizedDescription)")
            }
            
        case "write":
            guard let content = arguments["content"] as? String else {
                return ToolResult(success: false, message: "Content parameter required for write operations")
            }
            do {
                try content.write(to: url, atomically: true, encoding: .utf8)
                return ToolResult(success: true, message: "File written successfully")
            } catch {
                return ToolResult(success: false, message: "Failed to write file: \(error.localizedDescription)")
            }
            
        case "list":
            do {
                let contents = try fileManager.contentsOfDirectory(atPath: path)
                return ToolResult(success: true, data: contents, message: "Directory contents retrieved")
            } catch {
                return ToolResult(success: false, message: "Failed to list directory: \(error.localizedDescription)")
            }
            
        case "delete":
            do {
                try fileManager.removeItem(at: url)
                return ToolResult(success: true, message: "File deleted successfully")
            } catch {
                return ToolResult(success: false, message: "Failed to delete file: \(error.localizedDescription)")
            }
            
        default:
            return ToolResult(success: false, message: "Unknown operation: \(operation)")
        }
    }
}

// Text Analysis Tool
class TextAnalysisTool: AssistantTool {
    let name = "text_analysis"
    let description = "Analyze text for sentiment, summary, and key insights"
    let parameters = [
        ToolParameter(name: "text", type: .string, description: "Text to analyze"),
        ToolParameter(name: "analysis_type", type: .string, description: "Type of analysis: sentiment, summary, keywords", required: false, defaultValue: "summary")
    ]
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult {
        guard let text = arguments["text"] as? String else {
            return ToolResult(success: false, message: "Missing required parameter: text")
        }
        
        let analysisType = arguments["analysis_type"] as? String ?? "summary"
        let aiService = AIService()
        
        switch analysisType.lowercased() {
        case "sentiment":
            if let sentiment = await aiService.analyzeSentiment(text) {
                return ToolResult(success: true, data: sentiment, message: "Sentiment analysis completed")
            } else {
                return ToolResult(success: false, message: "Failed to analyze sentiment")
            }
            
        case "summary":
            if let summary = await aiService.summarizeText(text) {
                return ToolResult(success: true, data: summary, message: "Text summarization completed")
            } else {
                return ToolResult(success: false, message: "Failed to generate summary")
            }
            
        case "keywords":
            // Extract key phrases/words (simplified implementation)
            let words = text.components(separatedBy: .whitespacesAndNewlines)
                .filter { $0.count > 3 }
                .prefix(10)
            return ToolResult(success: true, data: Array(words), message: "Keywords extracted")
            
        default:
            return ToolResult(success: false, message: "Unknown analysis type: \(analysisType)")
        }
    }
}

// System Information Tool
class SystemInfoTool: AssistantTool {
    let name = "system_info"
    let description = "Get system information like memory usage, disk space, and running processes"
    let parameters = [
        ToolParameter(name: "info_type", type: .string, description: "Type of info: memory, disk, date, processes")
    ]
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult {
        guard let infoType = arguments["info_type"] as? String else {
            return ToolResult(success: false, message: "Missing required parameter: info_type")
        }
        
        switch infoType.lowercased() {
        case "memory":
            let processInfo = ProcessInfo.processInfo
            let memory = processInfo.physicalMemory
            let formattedMemory = ByteCountFormatter.string(fromByteCount: Int64(memory), countStyle: .memory)
            return ToolResult(success: true, data: formattedMemory, message: "Memory information retrieved")
            
        case "disk":
            let homeURL = FileManager.default.homeDirectoryForCurrentUser
            do {
                let resourceValues = try homeURL.resourceValues(forKeys: [.volumeAvailableCapacityKey, .volumeTotalCapacityKey])
                let available = resourceValues.volumeAvailableCapacity ?? 0
                let total = resourceValues.volumeTotalCapacity ?? 0
                let diskInfo = [
                    "available": ByteCountFormatter.string(fromByteCount: Int64(available), countStyle: .file),
                    "total": ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file)
                ]
                return ToolResult(success: true, data: diskInfo, message: "Disk information retrieved")
            } catch {
                return ToolResult(success: false, message: "Failed to get disk information")
            }
            
        case "date":
            let now = Date()
            let formatter = DateFormatter()
            formatter.dateStyle = .full
            formatter.timeStyle = .medium
            return ToolResult(success: true, data: formatter.string(from: now), message: "Current date and time")
            
        case "processes":
            // Simplified process info
            let processInfo = ProcessInfo.processInfo
            let info: [String: Any] = [
                "process_name": processInfo.processName,
                "process_id": processInfo.processIdentifier,
                "system_uptime": processInfo.systemUptime
            ]
            return ToolResult(success: true, data: info, message: "Process information retrieved")
            
        default:
            return ToolResult(success: false, message: "Unknown info type: \(infoType)")
        }
    }
}

// Calculator Tool
class CalculatorTool: AssistantTool {
    let name = "calculator"
    let description = "Perform mathematical calculations"
    let parameters = [
        ToolParameter(name: "expression", type: .string, description: "Mathematical expression to evaluate")
    ]
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult {
        guard let expression = arguments["expression"] as? String else {
            return ToolResult(success: false, message: "Missing required parameter: expression")
        }
        
        let mathExpression = NSExpression(format: expression)
        
        if let result = mathExpression.expressionValue(with: nil, context: nil) {
            return ToolResult(success: true, data: result, message: "Calculation completed")
        } else {
            return ToolResult(success: false, message: "Invalid mathematical expression")
        }
    }
}

// Date and Time Tool
class DateTimeTool: AssistantTool {
    let name = "datetime"
    let description = "Get date and time information, format dates, and calculate time differences"
    let parameters = [
        ToolParameter(name: "operation", type: .string, description: "Operation: now, format, add, subtract"),
        ToolParameter(name: "date", type: .string, description: "Date string (for format operations)", required: false),
        ToolParameter(name: "format", type: .string, description: "Date format string", required: false),
        ToolParameter(name: "amount", type: .integer, description: "Amount to add/subtract", required: false),
        ToolParameter(name: "unit", type: .string, description: "Time unit: seconds, minutes, hours, days", required: false)
    ]
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult {
        guard let operation = arguments["operation"] as? String else {
            return ToolResult(success: false, message: "Missing required parameter: operation")
        }
        
        let now = Date()
        let formatter = DateFormatter()
        
        switch operation.lowercased() {
        case "now":
            formatter.dateStyle = .full
            formatter.timeStyle = .medium
            return ToolResult(success: true, data: formatter.string(from: now), message: "Current date and time")
            
        case "format":
            guard let dateString = arguments["date"] as? String,
                  let formatString = arguments["format"] as? String else {
                return ToolResult(success: false, message: "Date and format parameters required")
            }
            
            formatter.dateFormat = formatString
            if let date = formatter.date(from: dateString) {
                return ToolResult(success: true, data: formatter.string(from: date), message: "Date formatted")
            } else {
                return ToolResult(success: false, message: "Invalid date format")
            }
            
        default:
            return ToolResult(success: false, message: "Unknown operation: \(operation)")
        }
    }
}

// Notes Tool
class NotesTool: AssistantTool {
    let name = "notes"
    let description = "Create, read, and manage simple text notes"
    let parameters = [
        ToolParameter(name: "operation", type: .string, description: "Operation: create, read, list, delete"),
        ToolParameter(name: "title", type: .string, description: "Note title", required: false),
        ToolParameter(name: "content", type: .string, description: "Note content", required: false)
    ]
    
    private let notesDirectory: URL = {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documentsPath.appendingPathComponent("AIAssistantNotes")
    }()
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult {
        guard let operation = arguments["operation"] as? String else {
            return ToolResult(success: false, message: "Missing required parameter: operation")
        }
        
        let fileManager = FileManager.default
        
        // Ensure notes directory exists
        if !fileManager.fileExists(atPath: notesDirectory.path) {
            try fileManager.createDirectory(at: notesDirectory, withIntermediateDirectories: true)
        }
        
        switch operation.lowercased() {
        case "create":
            guard let title = arguments["title"] as? String,
                  let content = arguments["content"] as? String else {
                return ToolResult(success: false, message: "Title and content parameters required")
            }
            
            let noteFile = notesDirectory.appendingPathComponent("\(title).txt")
            do {
                try content.write(to: noteFile, atomically: true, encoding: .utf8)
                return ToolResult(success: true, message: "Note '\(title)' created successfully")
            } catch {
                return ToolResult(success: false, message: "Failed to create note: \(error.localizedDescription)")
            }
            
        case "list":
            do {
                let noteFiles = try fileManager.contentsOfDirectory(at: notesDirectory, includingPropertiesForKeys: nil)
                let noteNames = noteFiles.map { $0.deletingPathExtension().lastPathComponent }
                return ToolResult(success: true, data: noteNames, message: "Notes listed successfully")
            } catch {
                return ToolResult(success: false, message: "Failed to list notes: \(error.localizedDescription)")
            }
            
        case "read":
            guard let title = arguments["title"] as? String else {
                return ToolResult(success: false, message: "Title parameter required")
            }
            
            let noteFile = notesDirectory.appendingPathComponent("\(title).txt")
            do {
                let content = try String(contentsOf: noteFile, encoding: .utf8)
                return ToolResult(success: true, data: content, message: "Note read successfully")
            } catch {
                return ToolResult(success: false, message: "Failed to read note: \(error.localizedDescription)")
            }
            
        default:
            return ToolResult(success: false, message: "Unknown operation: \(operation)")
        }
    }
}

// Reminders Tool
class RemindersTool: AssistantTool {
    let name = "reminders"
    let description = "Create, read, and manage reminders using EventKit"
    let parameters = [
        ToolParameter(name: "operation", type: .string, description: "Operation: create, list, complete, delete"),
        ToolParameter(name: "title", type: .string, description: "Reminder title", required: false),
        ToolParameter(name: "notes", type: .string, description: "Reminder notes", required: false),
        ToolParameter(name: "due_date", type: .string, description: "Due date in ISO format (yyyy-MM-dd'T'HH:mm:ss)", required: false),
        ToolParameter(name: "reminder_id", type: .string, description: "Reminder identifier for complete/delete operations", required: false)
    ]
    
    private let store = EKEventStore()
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult {
        guard let operation = arguments["operation"] as? String else {
            return ToolResult(success: false, message: "Missing required parameter: operation")
        }
        
        // Request access if needed
        let granted = await withCheckedContinuation { continuation in
            store.requestFullAccessToReminders { granted, error in
                continuation.resume(returning: granted)
            }
        }
        
        guard granted else {
            return ToolResult(success: false, message: "Reminders access not granted")
        }
        
        switch operation.lowercased() {
        case "create":
            guard let title = arguments["title"] as? String else {
                return ToolResult(success: false, message: "Title parameter required for create operations")
            }
            
            let reminder = EKReminder(eventStore: store)
            reminder.title = title
            reminder.notes = arguments["notes"] as? String
            
            if let dueDateString = arguments["due_date"] as? String {
                let formatter = ISO8601DateFormatter()
                if let dueDate = formatter.date(from: dueDateString) {
                    let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: dueDate)
                    reminder.dueDateComponents = components
                }
            }
            
            reminder.calendar = store.defaultCalendarForNewReminders()
            
            do {
                try store.save(reminder, commit: true)
                return ToolResult(success: true, message: "Reminder '\(title)' created successfully")
            } catch {
                return ToolResult(success: false, message: "Failed to create reminder: \(error.localizedDescription)")
            }
            
        case "list":
            let predicate = store.predicateForReminders(in: nil)
            let reminders = await withCheckedContinuation { continuation in
                store.fetchReminders(matching: predicate) { reminders in
                    continuation.resume(returning: reminders ?? [])
                }
            }
            
            let reminderList = reminders.map { reminder in
                var info = "• \(reminder.title ?? "Untitled")"
                if reminder.isCompleted {
                    info += " ✓"
                }
                if let dueDate = reminder.dueDateComponents?.date {
                    let formatter = DateFormatter()
                    formatter.dateStyle = .short
                    formatter.timeStyle = .short
                    info += " (Due: \(formatter.string(from: dueDate)))"
                }
                return info
            }.joined(separator: "\n")
            
            return ToolResult(success: true, data: reminderList, message: "Found \(reminders.count) reminders")
            
        case "complete":
            guard let reminderId = arguments["reminder_id"] as? String else {
                return ToolResult(success: false, message: "reminder_id parameter required for complete operations")
            }
            
            let predicate = store.predicateForReminders(in: nil)
            let reminders = await withCheckedContinuation { continuation in
                store.fetchReminders(matching: predicate) { reminders in
                    continuation.resume(returning: reminders ?? [])
                }
            }
            
            guard let reminder = reminders.first(where: { $0.calendarItemIdentifier == reminderId }) else {
                return ToolResult(success: false, message: "Reminder not found")
            }
            
            reminder.isCompleted = true
            do {
                try store.save(reminder, commit: true)
                return ToolResult(success: true, message: "Reminder completed successfully")
            } catch {
                return ToolResult(success: false, message: "Failed to complete reminder: \(error.localizedDescription)")
            }
            
        default:
            return ToolResult(success: false, message: "Unknown operation: \(operation). Supported: create, list, complete")
        }
    }
}
