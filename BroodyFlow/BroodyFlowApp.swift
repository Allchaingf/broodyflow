//
//  BroodyFlowApp.swift
//  BroodyFlow
//
//  App entry. Injects shared state and applies the theme app-wide.
//

import SwiftUI

@main
struct BroodyFlowApp: App {
    @StateObject private var store = Store()
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(settings)
                .preferredColorScheme(settings.theme.colorScheme)
                .accentColor(BF.primary)
        }
    }
}
