//
//  OnboardingView.swift
//  Portion - Gamified Onboarding
//

import SwiftUI

struct OnboardingView: View {
    @StateObject private var viewModel = OnboardingViewModel()
    @EnvironmentObject var appViewModel: AppViewModel
    
    var body: some View {
        ZStack {
            LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            
            TabView(selection: $viewModel.currentStep) {
                WelcomeStepView().tag(0)
                CharacterSelectionView(selectedCharacter: $viewModel.selectedCharacter).tag(1)
                PersonalInfoView(height: $viewModel.height, startingWeight: $viewModel.startingWeight, goalWeight: $viewModel.goalWeight).tag(2)
                ActivityLevelView(activityLevel: $viewModel.activityLevel).tag(3)
                GoalDateView(goalDate: $viewModel.goalDate).tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            
            VStack {
                Spacer()
                HStack(spacing: 16) {
                    if viewModel.currentStep > 0 {
                        Button("Back") {
                            withAnimation { viewModel.currentStep -= 1 }
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    }
                    Spacer()
                    Button(viewModel.currentStep == 4 ? "Start Journey! 🚀" : "Next") {
                        if viewModel.currentStep == 4 {
                            Task { await viewModel.completeOnboarding(appViewModel: appViewModel) }
                        } else {
                            withAnimation { viewModel.currentStep += 1 }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.white)
                    .foregroundStyle(.blue)
                    .disabled(!viewModel.canProceed)
                }
                .padding()
                .background(.ultraThinMaterial)
            }
        }
    }
}

struct WelcomeStepView: View {
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            Text("🎯")
                .font(.system(size: 120))
                .shadow(radius: 10)
            Text("Welcome to Portion")
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(.white)
            Text("Your gamified fitness journey starts here!")
                .font(.title3)
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
        }
    }
}

struct CharacterSelectionView: View {
    @Binding var selectedCharacter: Character?
    let columns = [GridItem(.adaptive(minimum: 100))]
    
    var body: some View {
        VStack(spacing: 30) {
            VStack(spacing: 10) {
                Text("Choose Your Hero")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(.white)
                Text("Select your character")
                    .foregroundStyle(.white.opacity(0.8))
            }
            
            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(Character.allCases, id: \.self) { character in
                    CharacterCard(character: character, isSelected: selectedCharacter == character)
                        .onTapGesture {
                            withAnimation(.spring()) { selectedCharacter = character }
                        }
                }
            }
            .padding()
            Spacer()
        }
        .padding()
    }
}

struct CharacterCard: View {
    let character: Character
    let isSelected: Bool
    
    var cardColor: Color {
        switch character.color {
        case "blue": return .blue
        case "purple": return .purple
        case "green": return .green
        case "orange": return .orange
        case "red": return .red
        default: return .blue
        }
    }
    
    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(isSelected ? cardColor : Color.white.opacity(0.3))
                    .frame(width: 90, height: 90)
                    .shadow(color: isSelected ? cardColor.opacity(0.6) : .clear, radius: 15)
                    .scaleEffect(isSelected ? 1.1 : 1.0)
                
                Text(character.emoji)
                    .font(.system(size: 50))
            }
            
            Text(character.rawValue)
                .font(.headline)
                .foregroundColor(isSelected ? .white : .white.opacity(0.7))
        }
        .animation(.spring(), value: isSelected)
    }
}

struct PersonalInfoView: View {
    @Binding var height: Double
    @Binding var startingWeight: Double
    @Binding var goalWeight: Double
    
    var body: some View {
        VStack(spacing: 32) {
            Text("Your Stats")
                .font(.system(size: 42, weight: .bold))
                .foregroundStyle(.white)
            
            VStack(spacing: 24) {
                StatInputField(title: "Height (cm)", emoji: "📏", value: $height)
                StatInputField(title: "Current Weight (kg)", emoji: "⚖️", value: $startingWeight)
                StatInputField(title: "Goal Weight (kg)", emoji: "🎯", value: $goalWeight)
            }
            .padding()
            Spacer()
        }
        .padding()
    }
}

struct StatInputField: View {
    let title: String
    let emoji: String
    @Binding var value: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(emoji)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            TextField("", value: $value, format: .number)
                .keyboardType(.decimalPad)
                .font(.title3)
                .padding()
                .background(Color.white.opacity(0.2))
                .cornerRadius(12)
                .foregroundStyle(.white)
        }
    }
}

struct ActivityLevelView: View {
    @Binding var activityLevel: ActivityLevel?
    
    var body: some View {
        VStack(spacing: 30) {
            VStack(spacing: 10) {
                Text("Activity Level")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(.white)
                Text("How active are you?")
                    .foregroundStyle(.white.opacity(0.8))
            }
            
            VStack(spacing: 12) {
                ForEach(ActivityLevel.allCases, id: \.self) { level in
                    Button {
                        withAnimation { activityLevel = level }
                    } label: {
                        HStack {
                            Text(level.rawValue)
                                .foregroundColor(.white)
                            Spacer()
                            if activityLevel == level {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            }
                        }
                        .padding()
                        .background(activityLevel == level ? Color.white.opacity(0.3) : Color.white.opacity(0.1))
                        .cornerRadius(12)
                    }
                }
            }
            .padding()
            Spacer()
        }
        .padding()
    }
}

struct GoalDateView: View {
    @Binding var goalDate: Date
    
    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 10) {
                Text("Set Your Goal")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(.white)
                Text("When do you want to reach your goal?")
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
            }
            
            DatePicker("Target Date", selection: $goalDate, in: Date()..., displayedComponents: [.date])
                .datePickerStyle(.graphical)
                .padding()
                .background(Color.white.opacity(0.2))
                .cornerRadius(20)
                .padding()
            
            Spacer()
        }
        .padding()
    }
}

class OnboardingViewModel: ObservableObject {
    @Published var currentStep = 0
    @Published var selectedCharacter: Character?
    @Published var height: Double = 170
    @Published var startingWeight: Double = 70
    @Published var goalWeight: Double = 65
    @Published var activityLevel: ActivityLevel?
    @Published var goalDate = Calendar.current.date(byAdding: .month, value: 3, to: Date()) ?? Date()
    
    var canProceed: Bool {
        switch currentStep {
        case 0: return true
        case 1: return selectedCharacter != nil
        case 2: return height > 0 && startingWeight > 0 && goalWeight > 0
        case 3: return activityLevel != nil
        case 4: return goalDate > Date()
        default: return false
        }
    }
    
    func completeOnboarding(appViewModel: AppViewModel) async {
        guard let character = selectedCharacter, let activityLevel = activityLevel else { return }
        
        let profile = UserProfile(
            userId: "",
            character: character,
            startingWeight: startingWeight,
            goalWeight: goalWeight,
            height: height,
            activityLevel: activityLevel,
            goalDate: goalDate
        )
        
        await appViewModel.completeOnboarding(with: profile)
    }
}
