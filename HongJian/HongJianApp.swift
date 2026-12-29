import SwiftUI

@main
struct HongJianApp: App {
    @StateObject private var settings: AppSettings
    @StateObject private var browser: BrowserController

    init() {
        let settings = AppSettings.shared
        _settings = StateObject(wrappedValue: settings)
        _browser = StateObject(wrappedValue: BrowserController(settings: settings))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(browser)
        }
    }
}
