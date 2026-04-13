//
//  File.swift
//  ArtificialIntelligence
//
//  Created by Theo Sementa on 06/04/2026.
//

import Foundation
import MLX
import MLXVLM
import MLXLMCommon
import UIKit

@MainActor @Observable
public final class VLMService {

    public var downloadProgress: Int = 0
    public var isRunning: Bool = false
    public var streamingOutput: String = ""

    public var selectedModel: ModelOption = .qwen3_4b_4bit
    private let parameters: GenerateParameters = GenerateParameters(temperature: 0.2)

    private var modelContext: ModelContext? = nil

    public init() {
        setGPUCacheLimit()
    }

}

// MARK: - Computed variables
extension VLMService {

    public var isModelLoaded: Bool {
        modelContext != nil
    }

}

// MARK: - Public methods
extension VLMService {
    
    public func loadModel() async throws {
        guard isModelLoaded == false else { return }
        
#if targetEnvironment(simulator)
        throw VLMError.simulatorNotSupported
#endif
        
        modelContext = try await MLXLMCommon.loadModel(configuration: selectedModel.configuration) { progress in
            Task { @MainActor in
                self.downloadProgress = Int(progress.fractionCompleted * 100)
            }
        }
    }
    
    public func generateResponse(uiImage: UIImage) async {
        guard let modelContext, !isRunning else { return }
        guard let ciImage = CIImage(image: uiImage) else { return }

        isRunning = true
        streamingOutput = ""

        defer { isRunning = false }

        do {
            let lmInput = try await modelContext.processor.prepare(
                input: UserInput(
                    chat: [
                        Chat.Message(
                            role: .user,
                            content: "Describe the main subject of this photo.",
                            images: [
                                .ciImage(ciImage)
                            ]
                        )
                    ]
                )
            )

            let stream = try MLXLMCommon.generate(
                input: lmInput,
                cache: nil,
                parameters: parameters,
                context: modelContext
            )

            var output = ""
            for await generation in stream {
                if let chunk = generation.chunk {
                    output += chunk
                    streamingOutput = output
                }
            }
        } catch {
            streamingOutput = "Erreur: \(error.localizedDescription)"
        }
    }

    public func reset() {
        streamingOutput = ""
    }
    
}

// MARK: - Private methods
private extension VLMService {

    func setGPUCacheLimit() {
        let memory = ProcessInfo.processInfo.physicalMemory
        let cacheLimit = memory / 4
        Memory.cacheLimit = Int(cacheLimit)
    }

}
