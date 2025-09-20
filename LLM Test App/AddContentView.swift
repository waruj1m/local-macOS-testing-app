//
//  AddContentView.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import SwiftUI

struct AddContentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title: String = ""
    @State private var content: String = ""
    @State private var showingError = false
    @State private var errorMessage = ""
    
    let onSave: (String, String) -> Void
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Enter a title", text: $title)
                        .textFieldStyle(.roundedBorder)
                } header: {
                    Text("Title")
                } footer: {
                    Text("Give your content a descriptive title")
                        .foregroundStyle(.secondary)
                }
                
                Section {
                    TextEditor(text: $content)
                        .frame(minHeight: 200)
                        .font(.body)
                } header: {
                    Text("Content")
                } footer: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Write your content here. The AI will analyze it for:")
                            .foregroundStyle(.secondary)
                        
                        HStack {
                            Image(systemName: "text.badge.checkmark")
                                .foregroundStyle(.blue)
                            Text("Summarization")
                        }
                        .font(.caption)
                        
                        HStack {
                            Image(systemName: "heart.text.square")
                                .foregroundStyle(.green)
                            Text("Sentiment Analysis")
                        }
                        .font(.caption)
                        
                        HStack {
                            Image(systemName: "lightbulb")
                                .foregroundStyle(.orange)
                            Text("Improvement Suggestions")
                        }
                        .font(.caption)
                    }
                }
                
                Section {
                    HStack {
                        Button("Cancel") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                        
                        Spacer()
                        
                        Button("Save") {
                            saveContent()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || 
                                content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .navigationTitle("Add Content")
            .alert("Error", isPresented: $showingError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
        .frame(width: 500, height: 600)
    }
    
    private func saveContent() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedTitle.isEmpty else {
            showError("Please enter a title")
            return
        }
        
        guard !trimmedContent.isEmpty else {
            showError("Please enter some content")
            return
        }
        
        onSave(trimmedTitle, trimmedContent)
        dismiss()
    }
    
    private func showError(_ message: String) {
        errorMessage = message
        showingError = true
    }
}

#Preview {
    AddContentView { title, content in
        print("Saved: \(title) - \(content)")
    }
}
