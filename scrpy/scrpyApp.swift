import SwiftUI

@main
struct ScrpyApp: App {
    @StateObject private var viewModel = ConnectionViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .frame(minWidth: 520, minHeight: 580)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 520, height: 580)

        Settings {
            SettingsView()
                .environmentObject(viewModel)
        }
    }
}
