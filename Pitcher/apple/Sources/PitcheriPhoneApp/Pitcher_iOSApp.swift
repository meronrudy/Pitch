#if os(iOS)
import SwiftData
import SwiftUI

@main
struct PitcheriPhoneApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(
            for: [
                LocalAthleteMirror.self,
                LocalThrowingSessionMirror.self,
                LocalThrowingEventMirror.self,
                LocalVideoAssetMirror.self,
                LocalMechanicalObservationMirror.self
            ]
        )
    }
}
#endif
