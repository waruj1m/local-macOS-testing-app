//
//  Item.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import Foundation
import SwiftData

@Model
final class ContentItem {
    var id: UUID
    var title: String
    var content: String
    var timestamp: Date
    var summary: String?
    var sentiment: String?
    var aiAnalysisDate: Date?
    
    init(title: String, content: String, timestamp: Date = Date()) {
        self.id = UUID()
        self.title = title
        self.content = content
        self.timestamp = timestamp
        self.summary = nil
        self.sentiment = nil
        self.aiAnalysisDate = nil
    }
}
