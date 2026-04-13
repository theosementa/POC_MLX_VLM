//
//  ContentView.swift
//  POC_MLX_VLM
//
//  Created by Theo Sementa on 06/04/2026.
//

import SwiftUI
import ArtificialIntelligence

struct ContentView: View {

    // MARK: - States
    @State private var vlmService = VLMService()
    @State private var cameraManager = CameraManager()
    @State private var capturedImage: UIImage?

    // MARK: - Body
    var body: some View {
        if !vlmService.isModelLoaded {
            loadModelView
        } else if let image = capturedImage {
            resultView(image: image)
        } else {
            cameraView
        }
    }

}

// MARK: - Load Model View
private extension ContentView {

    var loadModelView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "eye.circle")
                .font(.system(size: 64))
                .foregroundStyle(.tint)

            Text("POC MLX VLM")
                .font(.title.bold())

            if vlmService.downloadProgress > 0 {
                VStack(spacing: 8) {
                    ProgressView(value: Double(vlmService.downloadProgress), total: 100)
                    Text("Téléchargement... \(vlmService.downloadProgress)%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 40)
            } else {
                Picker("Modèle", selection: $vlmService.selectedModel) {
                    ForEach(ModelOption.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.menu)

                Button("Charger le modèle") {
                    Task {
                        do {
                            try await vlmService.loadModel()
                        } catch {
                            print("Error: \(error.localizedDescription)")
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

            Spacer()
        }
    }

}

// MARK: - Camera View
private extension ContentView {

    var cameraView: some View {
        ZStack {
            CameraPreview(session: cameraManager.session)
                .ignoresSafeArea()

            VStack {
                Spacer()

                Button {
                    Task {
                        guard let image = try? await cameraManager.capturePhoto() else { return }
                        capturedImage = image
                        await vlmService.generateResponse(uiImage: image)
                    }
                } label: {
                    ZStack {
                        Circle()
                            .stroke(.white.opacity(0.5), lineWidth: 4)
                            .frame(width: 82, height: 82)
                        Circle()
                            .fill(.white)
                            .frame(width: 68, height: 68)
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .task {
            await cameraManager.setup()
        }
    }

}

// MARK: - Result View
private extension ContentView {

    func resultView(image: UIImage) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)

                    Group {
                        if vlmService.isRunning && vlmService.streamingOutput.isEmpty {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("Réflexion en cours...")
                                    .foregroundStyle(.secondary)
                            }
                        } else {
                            Text(vlmService.streamingOutput)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }

            Divider()

            Button {
                capturedImage = nil
                vlmService.reset()
            } label: {
                Label("Nouvelle photo", systemImage: "camera")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding()
            .disabled(vlmService.isRunning)
        }
    }

}

#Preview {
    ContentView()
}
