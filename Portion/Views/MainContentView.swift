//
//  MainContentView.swift
//  Portion
//
//  Created by Claude on 2025-12-30.
//

import SwiftUI
import Charts

struct MainContentView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showingAddItem = false
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)
            
            StatsView()
                .tabItem {
                    Label("Stats", systemImage: "chart.line.uptrend.xyaxis")
                }
                .tag(1)
            
            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.fill")
                }
                .tag(2)
        }
        .sheet(isPresented: $showingAddItem) {
            AddItemView()
        }
        .overlay(alignment: .bottomTrailing) {
            if selectedTab == 0 {
                Button {
                    showingAddItem = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.blue.gradient)
                        .background(Circle().fill(.white).padding(8))
                }
                .padding()
            }
        }
    }
}

// MARK: - Home View
struct HomeView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let profile = viewModel.userProfile {
                        CharacterHeaderCard(profile: profile)
                            .padding(.horizontal)
                        
                        ProgressCard(profile: profile)
                            .padding(.horizontal)
                    }
                    
                    RecentItemsSection()
                }
                .padding(.vertical)
            }
            .navigationTitle("Portion")
            .refreshable {
                await viewModel.syncWithFirebase()
            }
        }
    }
}

struct CharacterHeaderCard: View {
    let profile: UserProfile
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle()
                        .fill(Color.blue.gradient)
                        .frame(width: 60, height: 60)
                    
                    Text(String(profile.character.rawValue.prefix(1)))
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading) {
                    Text(profile.character.rawValue)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("\(Int(profile.currentWeight)) kg")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            
            Divider()
            
            HStack {
                StatLabel(title: "Start", value: "\(Int(profile.startingWeight)) kg")
                Spacer()
                StatLabel(title: "Current", value: "\(Int(profile.currentWeight)) kg")
                Spacer()
                StatLabel(title: "Goal", value: "\(Int(profile.goalWeight)) kg")
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

struct StatLabel: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
        }
    }
}

struct ProgressCard: View {
    let profile: UserProfile
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Progress")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(Int(profile.progressPercentage))% Complete")
                        .font(.title2)
                        .fontWeight(.bold)
                    Spacer()
                    Text("\(profile.daysRemaining) days left")
                        .foregroundStyle(.secondary)
                }
                
                ProgressView(value: profile.progressPercentage, total: 100)
                    .tint(.blue)
                
                HStack {
                    Text("\(String(format: "%.1f", profile.weightToLose)) kg to go")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    Text("BMI: \(String(format: "%.1f", profile.bmi))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

struct RecentItemsSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Entries")
                .font(.headline)
                .padding(.horizontal)
            
            if viewModel.items.isEmpty {
                ContentUnavailableView(
                    "No entries yet",
                    systemImage: "photo.on.rectangle.angled",
                    description: Text("Tap + to add your first entry")
                )
                .frame(height: 200)
            } else {
                ForEach(viewModel.groupedItems().prefix(7)) { group in
                    ItemGroupRow(group: group)
                }
            }
        }
    }
}

struct ItemGroupRow: View {
    let group: ItemGroup
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(group.date, style: .date)
                    .font(.headline)
                
                Spacer()
                
                if let weight = group.weight {
                    Text("\(String(format: "%.1f", weight)) kg")
                        .font(.subheadline)
                        .foregroundStyle(.blue)
                }
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(group.items) { item in
                        ItemCard(item: item)
                    }
                }
                .padding(.horizontal)
            }
            
            Divider()
                .padding(.horizontal)
        }
    }
}

struct ItemCard: View {
    let item: Item
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showingDeleteAlert = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let firstPhotoURL = item.localPhotoURLs.first,
               let image = LocalStorageManager.shared.loadPhoto(path: firstPhotoURL) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 120, height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 120, height: 120)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
            }
            
            if let calories = item.nutrition?.calories {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.orange)
                        .font(.caption)
                    Text("\(Int(calories)) cal")
                        .font(.caption)
                        .fontWeight(.medium)
                }
            }
            
            if let notes = item.notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption2)
                    .lineLimit(2)
                    .frame(width: 120)
            }
        }
        .contextMenu {
            Button(role: .destructive) {
                showingDeleteAlert = true
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .alert("Delete Entry?", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                Task {
                    await viewModel.deleteItem(item)
                }
            }
        }
    }
}

// MARK: - Stats View
struct StatsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let profile = viewModel.userProfile {
                        WeightChartCard(profile: profile)
                            .padding(.horizontal)
                        
                        CalorieChartCard()
                            .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Statistics")
        }
    }
}

struct WeightChartCard: View {
    let profile: UserProfile
    @EnvironmentObject var viewModel: AppViewModel
    
    var weightData: [(Date, Double)] {
        viewModel.getWeightHistory()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Weight Progress")
                .font(.headline)
            
            if weightData.isEmpty {
                Text("No weight data yet")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                Chart(weightData, id: \.0) { date, weight in
                    LineMark(
                        x: .value("Date", date),
                        y: .value("Weight", weight)
                    )
                    .foregroundStyle(.blue.gradient)
                    
                    PointMark(
                        x: .value("Date", date),
                        y: .value("Weight", weight)
                    )
                    .foregroundStyle(.blue)
                    
                    // Goal line
                    RuleMark(y: .value("Goal", profile.goalWeight))
                        .foregroundStyle(.green.opacity(0.5))
                        .lineStyle(StrokeStyle(dash: [5]))
                }
                .frame(height: 200)
                .chartYScale(domain: (profile.goalWeight - 5)...(profile.startingWeight + 5))
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

struct CalorieChartCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var calorieData: [(Date, Double)] {
        viewModel.getCalorieHistory()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Daily Calories")
                .font(.headline)
            
            if calorieData.isEmpty {
                Text("No calorie data yet")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                Chart(calorieData, id: \.0) { date, calories in
                    BarMark(
                        x: .value("Date", date),
                        y: .value("Calories", calories)
                    )
                    .foregroundStyle(.orange.gradient)
                }
                .frame(height: 200)
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

// MARK: - Profile View
struct ProfileView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showingEditWeight = false
    @State private var newWeight = ""
    
    var body: some View {
        NavigationStack {
            Form {
                if let profile = viewModel.userProfile {
                    Section("Character") {
                        HStack {
                            ZStack {
                                Circle()
                                    .fill(Color.blue.gradient)
                                    .frame(width: 50, height: 50)
                                
                                Text(String(profile.character.rawValue.prefix(1)))
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            
                            Text(profile.character.rawValue)
                                .font(.headline)
                        }
                    }
                    
                    Section("Current Stats") {
                        LabeledContent("Height", value: "\(Int(profile.height)) cm")
                        LabeledContent("Current Weight", value: "\(String(format: "%.1f", profile.currentWeight)) kg")
                        LabeledContent("Goal Weight", value: "\(String(format: "%.1f", profile.goalWeight)) kg")
                        LabeledContent("BMI", value: String(format: "%.1f", profile.bmi))
                        LabeledContent("Activity Level", value: profile.activityLevel.rawValue)
                    }
                    
                    Section("Goal") {
                        LabeledContent("Target Date", value: profile.goalDate, format: .dateTime.day().month().year())
                        LabeledContent("Days Remaining", value: "\(profile.daysRemaining)")
                        LabeledContent("Weight to Lose", value: "\(String(format: "%.1f", profile.weightToLose)) kg")
                    }
                    
                    Section {
                        Button("Update Weight") {
                            newWeight = String(format: "%.1f", profile.currentWeight)
                            showingEditWeight = true
                        }
                    }
                }
            }
            .navigationTitle("Profile")
        }
        .alert("Update Weight", isPresented: $showingEditWeight) {
            TextField("Weight (kg)", text: $newWeight)
                .keyboardType(.decimalPad)
            Button("Cancel", role: .cancel) { }
            Button("Update") {
                if let weight = Double(newWeight) {
                    Task {
                        await viewModel.updateWeight(weight)
                    }
                }
            }
        }
    }
}
