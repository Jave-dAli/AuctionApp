//
//  CameraPicker.swift
//  AuctionApp
//

import SwiftUI
import UIKit
import AVFoundation

enum CameraAccess {
    static var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    static func authorize() async -> Result<Void, AppError> {
        guard isCameraAvailable else {
            return .failure(.cameraUnavailable)
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return .success(())
        case .notDetermined:
            let granted = await withCheckedContinuation { continuation in
                AVCaptureDevice.requestAccess(for: .video) { granted in
                    continuation.resume(returning: granted)
                }
            }
            return granted ? .success(()) : .failure(.permissionDenied("Camera access was denied. You can enable it in Settings."))
        case .denied, .restricted:
            return .failure(.permissionDenied("Camera access is turned off. You can enable it in Settings, or choose a photo from your library."))
        @unknown default:
            return .failure(.cameraUnavailable)
        }
    }
}

struct ImageSourcePicker: UIViewControllerRepresentable {
    let source: UIImagePickerController.SourceType
    let onImage: (UIImage) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        if UIImagePickerController.isSourceTypeAvailable(source) {
            picker.sourceType = source
        }
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onImage: onImage, onCancel: onCancel)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onImage: (UIImage) -> Void
        let onCancel: () -> Void

        init(onImage: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
            self.onImage = onImage
            self.onCancel = onCancel
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            let edited = info[.editedImage] as? UIImage
            let original = info[.originalImage] as? UIImage
            if let image = edited ?? original {
                onImage(image)
            }
            onCancel()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }
    }
}
