//
//  PortionApp.swift
//  Portion - Gamified Edition
//

import SwiftUI
import FirebaseCore

@main
struct PortionApp: App {
    @StateObject private var appViewModel = AppViewModel()
    
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            if appViewModel.hasCompletedOnboarding {
                MainContentView()
                    .environmentObject(appViewModel)
            } else {
                OnboardingView()
                    .environmentObject(appViewModel)
            }
        }
    }
}
