//
//  SpendifyApp.swift
//  Spendify
//
//  Created by Sina Vosough Nia on 10/18/1404 AP.
//

import SwiftUI
import AppIntents
import CoreText

@main
struct SpendifyApp: App {
    init() {
        if let url = Bundle.main.url(forResource: "SpendifyGrid", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        SpendifyShortcuts.updateAppShortcutParameters()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
