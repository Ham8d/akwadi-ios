import SwiftUI

@main
struct AkwadiApp: App {
    @StateObject private var store = AkwadiStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
        }
    }
}
