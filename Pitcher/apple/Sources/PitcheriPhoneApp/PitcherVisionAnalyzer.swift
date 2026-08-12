#if os(iOS)
import AVFoundation
import Foundation
import Vision

enum PitcherVisionAnalyzer {
    static func observations(
        athleteID: UUID,
        sessionID: UUID,
        videoAssetID: UUID,
        videoURL: URL,
        preset: VideoCapturePreset
    ) throws -> [MechanicalObservation] {
        let asset = AVURLAsset(url: videoURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        let image = try generator.copyCGImage(at: .zero, actualTime: nil)

        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cgImage: image)
        try handler.perform([request])

        guard let pose = request.results?.first else {
            return []
        }

        let points = try pose.recognizedPoints(.all)
        let confidentPoints = points.values.filter { $0.confidence >= 0.35 }
        guard !confidentPoints.isEmpty else {
            return []
        }

        let meanConfidence = confidentPoints.reduce(0.0) { $0 + Double($1.confidence) } / Double(confidentPoints.count)
        let geometry = CaptureGeometry(
            preset: preset,
            cameraPositionDescription: preset == .openSide ? "open-side" : "rear",
            frameWidth: image.width,
            frameHeight: image.height
        )
        let metric = MechanicalMetric(
            name: "recognizedJoints",
            value: Double(confidentPoints.count),
            unit: "joints",
            confidence: meanConfidence
        )

        return [
            MechanicalObservation(
                athleteID: athleteID,
                sessionID: sessionID,
                kind: .bodyLandmarks2D,
                metrics: [metric],
                captureGeometry: geometry,
                modelVersion: "Apple Vision VNDetectHumanBodyPoseRequest",
                confidence: meanConfidence,
                sourceVideoID: videoAssetID
            )
        ]
    }
}
#endif
