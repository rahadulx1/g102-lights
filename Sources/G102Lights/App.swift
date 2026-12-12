import SwiftUI

@main
struct G102LightsApp: App {
    @StateObject private var controller = LightingController.shared

    var body: some Scene {
        MenuBarExtra {
            PopoverView().environmentObject(controller)
        } label: {
            Image(systemName: "computermouse.fill")
        }
        .menuBarExtraStyle(.window)
    }
}
