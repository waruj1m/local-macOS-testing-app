# AI Assistant macOS App

A local AI assistant app for macOS built with Apple's Foundation Models framework and the Tool protocol, providing intelligent conversational AI with powerful tool capabilities.

## Features

### 🧠 Local Apple Intelligence
- Powered by Apple's Foundation Models framework
- Runs completely locally on your Mac for privacy
- No internet connection required for AI functionality
- Optimized for Apple Silicon

### 🛠 Tool Protocol Implementation
The AI assistant has access to a comprehensive set of tools:

- **File Operations**: Read, write, list, and delete files
- **Text Analysis**: Summarization, sentiment analysis, and keyword extraction
- **System Information**: Memory usage, disk space, and system details
- **Calculator**: Mathematical calculations and expressions
- **Date & Time**: Date formatting, time calculations
- **Notes Management**: Create and manage simple text notes

### 💬 Conversational Interface
- Natural chat-based interaction
- Real-time typing indicators
- Tool call visualization
- Chat history management
- Error handling and recovery

### 📚 Content Library
- Store and manage text content
- AI-powered analysis and insights
- Sentiment tracking
- Search and organization

## Architecture

### Tool Protocol System
The app implements a custom `AssistantTool` protocol that enables the AI to:
- Discover available tools dynamically
- Execute tools with structured parameters
- Handle results and errors gracefully
- Provide detailed execution feedback

### Foundation Models Integration
- `LanguageModelSession` for conversational AI
- Specialized sessions for different tasks
- Optimized prompt engineering
- Temperature and generation controls

## Usage

### Basic Chat
Simply type your questions or requests in the chat interface. The AI will automatically determine when to use tools and provide helpful responses.

Example interactions:
- "What's the current time?"
- "Calculate 15% of 240"
- "Create a note called 'Meeting Notes' with today's agenda"
- "Read the file ~/Documents/report.txt and summarize it"
- "How much free disk space do I have?"

### Tool Integration
The AI can chain multiple tools together to complete complex tasks:
- File analysis with text summarization
- System monitoring with calculations
- Note creation with timestamp formatting

### Content Library
Use the Content Library tab to:
- Store important documents and text
- Get AI analysis and insights
- Track sentiment over time
- Organize your content

## Technical Details

### Requirements
- macOS Sequoia 15.0 or later
- Apple Silicon Mac (M1 or newer) recommended
- Apple Intelligence enabled

### Framework Dependencies
- SwiftUI for user interface
- SwiftData for data persistence
- Foundation Models for AI functionality
- AppIntents for system integration

### Tool Development
To add new tools, implement the `AssistantTool` protocol:

```swift
class CustomTool: AssistantTool {
    let name = "custom_tool"
    let description = "Description of what this tool does"
    let parameters = [
        ToolParameter(name: "param1", type: .string, description: "Parameter description")
    ]
    
    func execute(with arguments: [String: Any]) async throws -> ToolResult {
        // Tool implementation
    }
}
```

### Privacy & Security
- All AI processing happens locally on your device
- No data is sent to external servers
- File operations are sandboxed to your user directory
- Tool execution includes safety checks and validation

## Development

### Project Structure
```
LLM Test App/
├── LLM_Test_AppApp.swift      # Main app entry point
├── ContentView.swift          # Tab-based main interface
├── ChatView.swift             # AI chat interface
├── AIService.swift            # AI service and session management
├── ToolProtocol.swift         # Tool protocol and implementations
├── Item.swift                 # Content data model
├── ContentDetailView.swift    # Content analysis view
├── AddContentView.swift       # Content creation view
├── VisualIntelligenceView.swift  # Visual AI features
└── AppleIntelligenceIntegration.swift  # System integration
```

### Building
1. Open `LLM Test App.xcodeproj` in Xcode
2. Ensure your target is set to macOS
3. Build and run (⌘+R)

### Contributing
This is a demonstration app showcasing Apple's Foundation Models framework and Tool protocol implementation. Feel free to extend the tool system or improve the interface.

## License

MIT License - See LICENSE file for details.

---

Built with ❤️ using Apple's Foundation Models framework