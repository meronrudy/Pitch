#if os(macOS)
import SwiftUI

@main
struct PitcherMacApp: App {
    @StateObject private var model = PitcherMacAppModel()

    var body: some Scene {
        WindowGroup {
            MacRootView(model: model)
        }
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Generate Passport Manifest") {}
                    .keyboardShortcut("e")
            }
        }
    }
}
#endif
