//
//  PhotoCaptureMenu.swift
//  AuctionApp
//

import SwiftUI

struct PhotoCaptureMenu: View {
    var onImage: (UIImage) -> Void
    var onSample: () -> Void
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var cameraError: String?
    @State private var showSettings = false

    var body: some View {
        Menu {
            Button("Take photo") {
                Task { await openCamera() }
            }
            Button("Choose from library") {
                showLibrary = true
            }
            Button("Use sample photo") {
                onSample()
            }
        } label: {
            Label("Add photo", systemImage: "camera")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundColor(AppTheme.ink)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.line, lineWidth: 1))
        }
        .accessibilityLabel("Add photo")
        .sheet(isPresented: $showCamera) {
            ImageSourcePicker(source: .camera, onImage: onImage, onCancel: { showCamera = false })
        }
        .sheet(isPresented: $showLibrary) {
            ImageSourcePicker(source: .photoLibrary, onImage: onImage, onCancel: { showLibrary = false })
        }
        .alert("Camera", isPresented: Binding(get: { cameraError != nil }, set: { if !$0 { cameraError = nil } })) {
            Button("OK", role: .cancel) {}
            if showSettings {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        } message: {
            Text(cameraError ?? "")
        }
    }

    private func openCamera() async {
        let result = await CameraAccess.authorize()
        switch result {
        case .success:
            showCamera = true
            showSettings = false
        case .failure(let error):
            cameraError = error.localizedDescription
            if case .permissionDenied = error {
                showSettings = true
            } else {
                showSettings = false
            }
        }
    }
}
