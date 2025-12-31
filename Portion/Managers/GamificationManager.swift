//
//  GamificationManager.swift
//  Portion
//

import Foundation

struct Achievement: Codable, Identifiable {
    let id: String
    let title: String
    let description: String
    let emoji: String
    let requiredValue: Int
    var isUnlocked: Bool = false
    var unlockedDate: Date?
}

class GamificationManager: ObservableObject {
    static let shared = GamificationManager()
    
    @Published var showConfetti = false
    @Published var showLevelUp = false
    @Published var recentAchievement: Achievement?
    
    private init() {}
    
    // XP Awards
    func awardXP(for action: XPAction) -> Int {
        return action.xpValue
    }
    
    func calculateLevel(xp: Int) -> Int {
        return max(1, Int(sqrt(Double(xp) / 100)) + 1)
    }
    
    func xpForNextLevel(currentLevel: Int) -> Int {
        return currentLevel * 100
    }
    
    // Streak Management
    func updateStreak(lastActiveDate: Date) -> (streak: Int, shouldCelebrate: Bool) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let lastDay = calendar.startOfDay(for: lastActiveDate)
        
        let daysDiff = calendar.dateComponents([.day], from: lastDay, to: today).day ?? 0
        
        if daysDiff == 1 {
            return (1, true)  // Continue streak
        } else if daysDiff == 0 {
            return (0, false)  // Same day
        } else {
            return (-1, false)  // Streak broken
        }
    }
    
    // Achievements
    func checkAchievements(profile: UserProfile, items: [Item]) -> [Achievement] {
        var newAchievements: [Achievement] = []
        
        let allAchievements = [
            Achievement(id: "first_entry", title: "First Steps", description: "Log your first meal", emoji: "🎯", requiredValue: 1),
            Achievement(id: "week_streak", title: "Week Warrior", description: "7 day streak", emoji: "🔥", requiredValue: 7),
            Achievement(id: "month_streak", title: "Monthly Master", description: "30 day streak", emoji: "⭐️", requiredValue: 30),
            Achievement(id: "hundred_entries", title: "Century Club", description: "100 entries logged", emoji: "💯", requiredValue: 100),
            Achievement(id: "goal_reached", title: "Goal Crusher", description: "Reach your goal weight", emoji: "🏆", requiredValue: 1),
            Achievement(id: "level_10", title: "Rising Star", description: "Reach level 10", emoji: "🌟", requiredValue: 10),
            Achievement(id: "level_25", title: "Champion", description: "Reach level 25", emoji: "👑", requiredValue: 25),
            Achievement(id: "photo_master", title: "Photo Pro", description: "Upload 50 photos", emoji: "📸", requiredValue: 50),
        ]
        
        for var achievement in allAchievements {
            if profile.achievements.contains(achievement.id) {
                continue
            }
            
            let shouldUnlock: Bool
            switch achievement.id {
            case "first_entry":
                shouldUnlock = items.count >= 1
            case "week_streak":
                shouldUnlock = profile.streak >= 7
            case "month_streak":
                shouldUnlock = profile.streak >= 30
            case "hundred_entries":
                shouldUnlock = items.count >= 100
            case "goal_reached":
                shouldUnlock = profile.currentWeight <= profile.goalWeight
            case "level_10":
                shouldUnlock = profile.level >= 10
            case "level_25":
                shouldUnlock = profile.level >= 25
            case "photo_master":
                let photoCount = items.reduce(0) { $0 + $1.photoURLs.count + $1.localPhotoURLs.count }
                shouldUnlock = photoCount >= 50
            default:
                shouldUnlock = false
            }
            
            if shouldUnlock {
                achievement.isUnlocked = true
                achievement.unlockedDate = Date()
                newAchievements.append(achievement)
            }
        }
        
        return newAchievements
    }
    
    // Daily Challenges
    func getDailyChallenge() -> DailyChallenge {
        let challenges = [
            DailyChallenge(title: "Photo Proof", description: "Log all 3 meals today", emoji: "📸", xpReward: 50),
            DailyChallenge(title: "Calorie Tracker", description: "Track calories for every meal", emoji: "🔢", xpReward: 40),
            DailyChallenge(title: "Weight Check", description: "Record your weight today", emoji: "⚖️", xpReward: 30),
            DailyChallenge(title: "Nutrition Notes", description: "Add notes to 3 meals", emoji: "📝", xpReward: 35),
            DailyChallenge(title: "Balanced Day", description: "Log breakfast, lunch, and dinner", emoji: "🍽️", xpReward: 45),
        ]
        
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return challenges[dayOfYear % challenges.count]
    }
}

enum XPAction {
    case logMeal
    case logMealWithPhoto
    case logWeight
    case logCalories
    case completeDailyChallenge
    case maintainStreak
    case addNotes
    
    var xpValue: Int {
        switch self {
        case .logMeal: return 10
        case .logMealWithPhoto: return 15
        case .logWeight: return 20
        case .logCalories: return 15
        case .completeDailyChallenge: return 50
        case .maintainStreak: return 25
        case .addNotes: return 5
        }
    }
}

struct DailyChallenge: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let emoji: String
    let xpReward: Int
}
