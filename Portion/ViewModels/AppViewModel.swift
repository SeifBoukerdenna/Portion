//
//  AppViewModel.swift
//  Portion
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AppViewModel: ObservableObject {
    @Published var userProfile: UserProfile?
    @Published var items: [Item] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var hasCompletedOnboarding = false
    @Published var showConfetti = false
    @Published var showLevelUp = false
    @Published var newLevel: Int = 1
    @Published var recentAchievement: Achievement?
    
    private let firebaseManager = FirebaseManager.shared
    private let localManager = LocalStorageManager.shared
    private let gamificationManager = GamificationManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        checkOnboardingStatus()
        loadLocalData()
        
        firebaseManager.$currentUserId
            .dropFirst()
            .sink { [weak self] userId in
                if userId != nil {
                    Task { await self?.syncWithFirebase() }
                }
            }
            .store(in: &cancellables)
    }
    
    private func checkOnboardingStatus() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    }
    
    func completeOnboarding(with profile: UserProfile) async {
        isLoading = true
        
        localManager.saveUserProfile(profile)
        userProfile = profile
        
        do {
            try await firebaseManager.saveUserProfile(profile)
            UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
            hasCompletedOnboarding = true
        } catch {
            errorMessage = "Failed to save profile: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func loadLocalData() {
        userProfile = localManager.loadUserProfile()
        items = localManager.loadItems()
        updateStreakIfNeeded()
    }
    
    func syncWithFirebase() async {
        isLoading = true
        
        do {
            if let fetchedProfile = try await firebaseManager.fetchUserProfile() {
                userProfile = fetchedProfile
                localManager.saveUserProfile(fetchedProfile)
            }
            
            let fetchedItems = try await firebaseManager.fetchItems()
            items = fetchedItems
            localManager.saveItems(fetchedItems)
            
            let unsyncedItems = localManager.getUnsyncedItems()
            for item in unsyncedItems {
                _ = try await firebaseManager.saveItem(item)
            }
            
        } catch {
            errorMessage = "Sync failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // MARK: - Gamification
    private func updateStreakIfNeeded() {
        guard var profile = userProfile else { return }
        
        let (streakChange, shouldCelebrate) = gamificationManager.updateStreak(lastActiveDate: profile.lastActiveDate)
        
        if streakChange == 1 {
            profile.streak += 1
            profile.longestStreak = max(profile.longestStreak, profile.streak)
            if shouldCelebrate {
                awardXP(gamificationManager.awardXP(for: .maintainStreak))
            }
        } else if streakChange == -1 {
            profile.streak = 0
        }
        
        profile.lastActiveDate = Date()
        userProfile = profile
        localManager.saveUserProfile(profile)
        
        Task {
            try? await firebaseManager.saveUserProfile(profile)
        }
    }
    
    func awardXP(_ xp: Int) {
        guard var profile = userProfile else { return }
        
        let oldLevel = profile.level
        profile.xp += xp
        profile.level = gamificationManager.calculateLevel(xp: profile.xp)
        
        if profile.level > oldLevel {
            showLevelUp = true
            newLevel = profile.level
            triggerConfetti()
        }
        
        userProfile = profile
        localManager.saveUserProfile(profile)
        
        Task {
            try? await firebaseManager.saveUserProfile(profile)
        }
        
        checkAchievements()
    }
    
    func checkAchievements() {
        guard var profile = userProfile else { return }
        
        let newAchievements = gamificationManager.checkAchievements(profile: profile, items: items)
        
        for achievement in newAchievements {
            profile.achievements.append(achievement.id)
            recentAchievement = achievement
            awardXP(50) // Bonus XP for achievement
            triggerConfetti()
        }
        
        if !newAchievements.isEmpty {
            userProfile = profile
            localManager.saveUserProfile(profile)
            
            Task {
                try? await firebaseManager.saveUserProfile(profile)
            }
        }
    }
    
    func triggerConfetti() {
        showConfetti = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            self.showConfetti = false
        }
    }
    
    // MARK: - Item Operations
    func addItem(photos: [UIImage], notes: String? = nil, weight: Double? = nil, category: MealCategory? = nil, nutrition: NutritionInfo? = nil) async {
        guard let userId = firebaseManager.currentUserId else { return }
        
        isLoading = true
        var localPhotoURLs: [String] = []
        var firebasePhotoURLs: [String] = []
        
        for photo in photos {
            if let localURL = localManager.savePhoto(photo) {
                localPhotoURLs.append(localURL)
            }
        }
        
        var newItem = Item(
            userId: userId,
            timestamp: Date(),
            photoURLs: [],
            localPhotoURLs: localPhotoURLs,
            notes: notes,
            weight: weight,
            category: category,
            nutrition: nutrition
        )
        
        localManager.addItem(newItem)
        items.insert(newItem, at: 0)
        
        // Award XP
        var xpToAward = gamificationManager.awardXP(for: .logMeal)
        if !photos.isEmpty {
            xpToAward += gamificationManager.awardXP(for: .logMealWithPhoto)
        }
        if nutrition?.calories != nil {
            xpToAward += gamificationManager.awardXP(for: .logCalories)
        }
        if weight != nil {
            xpToAward += gamificationManager.awardXP(for: .logWeight)
        }
        if notes != nil && !notes!.isEmpty {
            xpToAward += gamificationManager.awardXP(for: .addNotes)
        }
        
        awardXP(xpToAward)
        
        do {
            let itemId = try await firebaseManager.saveItem(newItem)
            
            for photo in photos {
                let url = try await firebaseManager.uploadPhoto(photo, itemId: itemId)
                firebasePhotoURLs.append(url)
            }
            
            newItem.id = itemId
            newItem.photoURLs = firebasePhotoURLs
            try await firebaseManager.updateItem(newItem)
            
            localManager.updateItem(newItem)
            
            if let index = items.firstIndex(where: { $0.timestamp == newItem.timestamp }) {
                items[index] = newItem
            }
            
        } catch {
            errorMessage = "Failed to upload: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func deleteItem(_ item: Item) async {
        if let itemId = item.id {
            localManager.deleteItem(itemId)
        }
        items.removeAll { $0.id == item.id }
        
        do {
            if let itemId = item.id {
                try await firebaseManager.deleteItem(itemId)
            }
            
            for photoURL in item.photoURLs {
                try? await firebaseManager.deletePhoto(url: photoURL)
            }
            
            for localURL in item.localPhotoURLs {
                localManager.deletePhoto(path: localURL)
            }
        } catch {
            errorMessage = "Failed to delete: \(error.localizedDescription)"
        }
    }
    
    func updateWeight(_ weight: Double) async {
        guard var profile = userProfile else { return }
        
        profile.currentWeight = weight
        profile.dateUpdated = Date()
        userProfile = profile
        
        localManager.saveUserProfile(profile)
        
        do {
            try await firebaseManager.updateWeight(weight)
        } catch {
            errorMessage = "Failed to update weight: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Goals
    func addGoal(_ goal: Goal) async {
        guard var profile = userProfile else { return }
        
        profile.goals.append(goal)
        userProfile = profile
        
        localManager.saveUserProfile(profile)
        
        do {
            try await firebaseManager.saveUserProfile(profile)
        } catch {
            errorMessage = "Failed to add goal"
        }
    }
    
    func completeGoal(_ goalId: String) async {
        guard var profile = userProfile else { return }
        
        if let index = profile.goals.firstIndex(where: { $0.id == goalId }) {
            profile.goals[index].isCompleted = true
            profile.goals[index].completedDate = Date()
            
            userProfile = profile
            localManager.saveUserProfile(profile)
            
            awardXP(100) // Bonus for completing goal
            triggerConfetti()
            
            do {
                try await firebaseManager.saveUserProfile(profile)
            } catch {
                errorMessage = "Failed to update goal"
            }
        }
    }
    
    // MARK: - Data Export/Share
    func exportData(format: ExportFormat) -> URL? {
        guard let profile = userProfile else { return nil }
        
        switch format {
        case .csv:
            return ExportShareManager.shared.exportToCSV(profile: profile, items: items)
        case .json:
            return ExportShareManager.shared.exportToJSON(profile: profile, items: items)
        }
    }
    
    func generateShareImage() -> UIImage? {
        guard let profile = userProfile else { return nil }
        return ExportShareManager.shared.generateProgressImage(profile: profile)
    }
    
    // MARK: - Data Grouping & Stats
    func groupedItems() -> [ItemGroup] {
        let grouped = Dictionary(grouping: items) { item in
            Calendar.current.startOfDay(for: item.timestamp)
        }
        
        return grouped.map { ItemGroup(date: $0.key, items: $0.value) }
            .sorted { $0.date > $1.date }
    }
    
    func getWeightHistory() -> [(Date, Double)] {
        return items
            .compactMap { item -> (Date, Double)? in
                guard let weight = item.weight else { return nil }
                return (item.timestamp, weight)
            }
            .sorted { $0.0 < $1.0 }
    }
    
    func getCalorieHistory() -> [(Date, Double)] {
        let grouped = Dictionary(grouping: items) { item in
            Calendar.current.startOfDay(for: item.timestamp)
        }
        
        return grouped.map { (date, items) in
            let totalCalories = items.compactMap { $0.nutrition?.calories }.reduce(0, +)
            return (date, totalCalories)
        }
        .sorted { $0.0 < $1.0 }
    }
    
    func getNutritionBreakdown() -> (protein: Double, carbs: Double, fat: Double) {
        let recentItems = items.prefix(7) // Last week
        let totalProtein = recentItems.compactMap { $0.nutrition?.protein }.reduce(0, +)
        let totalCarbs = recentItems.compactMap { $0.nutrition?.carbs }.reduce(0, +)
        let totalFat = recentItems.compactMap { $0.nutrition?.fat }.reduce(0, +)
        
        return (totalProtein, totalCarbs, totalFat)
    }
}

enum ExportFormat {
    case csv
    case json
}
