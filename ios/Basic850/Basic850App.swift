import SwiftUI

@main
struct Basic850App: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(model.progress)
                .environmentObject(model.subscriptions)
                .environmentObject(model.speech)
                .task {
                    await model.bootstrap()
                }
        }
    }
}
