//
//  ContentView.swift
//  Portion
//
//  Created by Malik Macbook on 2025-12-30.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var appViewModel = AppViewModel()
    
    var body: some View {
        if appViewModel.hasCompletedOnboarding {
            MainContentView()
                .environmentObject(appViewModel)
        } else {
            OnboardingView()
                .environmentObject(appViewModel)
        }
    }
}

#Preview {
    ContentView()
}
