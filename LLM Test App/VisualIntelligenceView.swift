//
//  VisualIntelligenceView.swift
//  LLM Test App
//
//  Created by James Colby on 20/09/2025.
//

import SwiftUI
import Vision
import CoreML
import UniformTypeIdentifiers

struct VisualIntelligenceView: View {
    @State private var selectedImage: NSImage?
    @State private var analysisResult: String = ""
    @State private var isAnalyzing = false
    @State private var showingImagePicker = false
    
    var body: some View {
        VStack(spacing: 20) {
            headerSection
            
            if let image = selectedImage {
                imageDisplaySection(image: image)
            } else {
                imagePlaceholderSection
            }
            
            actionButtonsSection
            
            if !analysisResult.isEmpty {
                analysisResultSection
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.textBackgroundColor))
        .fileImporter(
            isPresented: $showingImagePicker,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            handleImageSelection(result)
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "eye.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.blue)
            
            Text("Visual Intelligence")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Analyze images using Apple's advanced Vision framework")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
    
    private func imageDisplaySection(image: NSImage) -> some View {
        VStack(spacing: 16) {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxHeight: 300)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(radius: 4)
            
            HStack {
                Text("Image Size: \(Int(image.size.width)) × \(Int(image.size.height))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Button("Remove") {
                    selectedImage = nil
                    analysisResult = ""
                }
                .buttonStyle(.bordered)
                .font(.caption)
            }
        }
    }
    
    private var imagePlaceholderSection: some View {
        VStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
                .frame(height: 200)
                .overlay {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 48))
                            .foregroundStyle(.tertiary)
                        
                        Text("Select an image to analyze")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                        
                        Text("Support for JPEG, PNG, HEIC, and more")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .onTapGesture {
                    showingImagePicker = true
                }
        }
    }
    
    private var actionButtonsSection: some View {
        HStack(spacing: 12) {
            Button(action: { showingImagePicker = true }) {
                Label("Select Image", systemImage: "photo")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            
            Button(action: analyzeImage) {
                HStack {
                    if isAnalyzing {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "eye")
                    }
                    Text("Analyze")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(selectedImage == nil || isAnalyzing)
        }
    }
    
    private var analysisResultSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Analysis Results", systemImage: "brain.head.profile")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(.blue)
            
            ScrollView {
                Text(analysisResult)
                    .font(.body)
                    .lineSpacing(4)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 200)
            .padding(16)
            .background(Color.blue.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    // MARK: - Actions
    
    private func handleImageSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            loadImage(from: url)
        case .failure(let error):
            print("Failed to select image: \(error)")
        }
    }
    
    private func loadImage(from url: URL) {
        guard let image = NSImage(contentsOf: url) else { return }
        selectedImage = image
        analysisResult = ""
    }
    
    private func analyzeImage() {
        guard let image = selectedImage else { return }
        
        isAnalyzing = true
        analysisResult = ""
        
        Task {
            let result = await performImageAnalysis(image)
            await MainActor.run {
                analysisResult = result
                isAnalyzing = false
            }
        }
    }
    
    private func performImageAnalysis(_ image: NSImage) async -> String {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return "Failed to process image"
        }
        
        var results: [String] = []
        
        // Object Detection
        if let objectResults = await detectObjects(in: cgImage) {
            results.append("🔍 Objects Detected:\n\(objectResults)")
        }
        
        // Text Recognition
        if let textResults = await recognizeText(in: cgImage) {
            results.append("📝 Text Recognition:\n\(textResults)")
        }
        
        // Image Classification
        if let classificationResults = await classifyImage(cgImage) {
            results.append("🏷️ Image Classification:\n\(classificationResults)")
        }
        
        return results.isEmpty ? "No analysis results available" : results.joined(separator: "\n\n")
    }
    
    private func detectObjects(in image: CGImage) async -> String? {
        return await withCheckedContinuation { continuation in
            let request = VNDetectRectanglesRequest { request, error in
                if let error = error {
                    continuation.resume(returning: "Error: \(error.localizedDescription)")
                    return
                }
                
                guard let observations = request.results as? [VNRectangleObservation], !observations.isEmpty else {
                    continuation.resume(returning: "No rectangular objects detected")
                    return
                }
                
                let descriptions = observations.prefix(5).enumerated().map { index, observation in
                    "• Rectangle \(index + 1): Confidence \(String(format: "%.1f", observation.confidence * 100))%"
                }
                
                continuation.resume(returning: descriptions.joined(separator: "\n"))
            }
            
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: "Error performing detection: \(error.localizedDescription)")
            }
        }
    }
    
    private func recognizeText(in image: CGImage) async -> String? {
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(returning: "Error: \(error.localizedDescription)")
                    return
                }
                
                guard let observations = request.results as? [VNRecognizedTextObservation], !observations.isEmpty else {
                    continuation.resume(returning: "No text detected")
                    return
                }
                
                let recognizedText = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }.joined(separator: " ")
                
                continuation.resume(returning: recognizedText.isEmpty ? "No readable text found" : recognizedText)
            }
            
            request.recognitionLevel = .accurate
            
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: "Error performing text recognition: \(error.localizedDescription)")
            }
        }
    }
    
    private func classifyImage(_ image: CGImage) async -> String? {
        return await withCheckedContinuation { continuation in
            let request = VNClassifyImageRequest { request, error in
                if let error = error {
                    continuation.resume(returning: "Error: \(error.localizedDescription)")
                    return
                }
                
                guard let observations = request.results as? [VNClassificationObservation], !observations.isEmpty else {
                    continuation.resume(returning: "No classification results")
                    return
                }
                
                let topResults = observations.prefix(3).map { observation in
                    "• \(observation.identifier): \(String(format: "%.1f", observation.confidence * 100))%"
                }
                
                continuation.resume(returning: topResults.joined(separator: "\n"))
            }
            
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: "Error performing classification: \(error.localizedDescription)")
            }
        }
    }
}

#Preview {
    VisualIntelligenceView()
}
