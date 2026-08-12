#if os(watchOS)
import SwiftUI

@main
struct PitcherWatchApp: App {
    @StateObject private var model = WatchAppModel()

    var body: some Scene {
        WindowGroup {
            WatchRootView(model: model)
        }
    }
}
#endif
