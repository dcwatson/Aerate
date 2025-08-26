//
//  AerateApp.swift
//  Aerate
//
//  Created by Daniel Watson on 8/25/25.
//

import SwiftUI

@main
struct AerateApp: App {
    init() {
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        MenuBarExtra("Aerate", systemImage: "wind") {
            ContentView()
        }
        .menuBarExtraStyle(.window)
    }
}
