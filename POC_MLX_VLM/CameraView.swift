//
//  CameraView.swift
//  POC_MLX_VLM
//
//  Created by Theo Sementa on 06/04/2026.
//

import SwiftUI
import AVFoundation

// MARK: - CameraManager

@MainActor @Observable
final class CameraManager: NSObject {

    let session = AVCaptureSession()

    private let photoOutput = AVCapturePhotoOutput()
    private var photoContinuation: CheckedContinuation<UIImage, any Error>?
    private var isConfigured = false

    func setup() async {
        guard !isConfigured else { return }

        let authorized = await AVCaptureDevice.requestAccess(for: .video)
        guard authorized else { return }

        session.beginConfiguration()

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera) else {
            session.commitConfiguration()
            return
        }

        if session.canAddInput(input) { session.addInput(input) }
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }

        session.commitConfiguration()
        isConfigured = true

        let session = self.session
        Task.detached {
            session.startRunning()
        }
    }

    func capturePhoto() async throws -> UIImage {
        try await withCheckedThrowingContinuation { continuation in
            self.photoContinuation = continuation
            self.photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }
    }
}

extension CameraManager: @preconcurrency AVCapturePhotoCaptureDelegate {

    nonisolated func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        let image: UIImage?
        if let data = photo.fileDataRepresentation() {
            image = UIImage(data: data)
        } else {
            image = nil
        }

        Task { @MainActor in
            if let error {
                self.photoContinuation?.resume(throwing: error)
            } else if let image {
                self.photoContinuation?.resume(returning: image)
            }
            self.photoContinuation = nil
        }
    }
}

// MARK: - CameraPreview

struct CameraPreview: UIViewRepresentable {

    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}

    class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
