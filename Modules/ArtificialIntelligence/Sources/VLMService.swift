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
final class VLMService {
    
    public var downloadProgress: Int = 0
    public var isRunning: Bool = false
    
    public var selectedModel: ModelOption = .qwen3_4b_4bit
    private let parameters: GenerateParameters = GenerateParameters(temperature: 0.2)
    
    private var modelContext: ModelContext? = nil
    private var streamingOutput: String = ""
    
    init() {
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
        guard let modelContext, !isRunning, let ciImage = uiImage.ciImage else { return }

        isRunning = true
        
        do {
            let lmInput = try await modelContext.processor.prepare(
                input: UserInput(
                    chat: [
                        Chat.Message(
                            role: .user,
                            content: "",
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
            
        }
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
