//
//  ModelOption.swift
//  ArtificialIntelligence
//
//  Created by Theo Sementa on 05/04/2026.
//

import Foundation
import MLXVLM
import MLXLMCommon

public enum ModelOption: String, CaseIterable {
    case qwen3_4b_4bit = "Qwen3 4B (4bit)"
}

extension ModelOption {
    
    public var systemPrompt: String {
        return """
            You are a vision assistant. When the user sends you a photo, describe the main object or subject visible in the image. Be concise and precise. Always answer in French.
            """
    }
    
    public var configuration: ModelConfiguration {
        var model = switch self {
        case .qwen3_4b_4bit:
            VLMRegistry.qwen3VL4BInstruct4Bit
        }
        
        model.defaultPrompt = systemPrompt
        return model
    }
    
}
