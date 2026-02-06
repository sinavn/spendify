//
//  SpendifyApp.swift
//  Spendify
//
//  Created by Sina Vosough Nia on 10/18/1404 AP.
//

import SwiftUI
import AppIntents

@main
struct SpendifyApp: App {
    init() {
        SpendifyShortcuts.updateAppShortcutParameters()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
