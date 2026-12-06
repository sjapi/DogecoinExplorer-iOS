//
//  CameraAccess.swift
//  DogecoinExplorer
//

import AVFoundation

/// Whether the camera exists and may be used; tests answer instead of the system.
protocol CameraAccess: Sendable {
    /// False on the simulator and on devices without a back camera.
    var isCameraAvailable: Bool { get }

    var authorizationStatus: AVAuthorizationStatus { get }

    /// Shows the system prompt the first time.
    func requestAccess() async -> Bool
}

struct SystemCameraAccess: CameraAccess {
    var isCameraAvailable: Bool {
        AVCaptureDevice.default(for: .video) != nil
    }

    var authorizationStatus: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }

    func requestAccess() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }
}
