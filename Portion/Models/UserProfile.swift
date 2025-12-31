//
//  UserProfile.swift
//  Portion
//
//  Enhanced with gamification
//

import Foundation
import FirebaseFirestore

enum Character: String, Codable, CaseIterable {
    case adlen = "Adlen"
    case hind = "Hind"
    case jazyl = "Jazyl"
    case ryame = "Ryame"
    case malik = "Malik"
    
    var emoji: String {
        switch self {
        case .adlen: return "💪"
        case .hind: return "🌟"
        case .jazyl: return "🎯"
        case .ryame: return "⚡️"
        case .malik: return "🔥"
        }
    }
    
    var color: String {
        switch self {
        case .adlen: return "blue"
        case .hind: return "purple"
        case .jazyl: return "green"
        case .ryame: return "orange"
        case .malik: return "red"
        }
    }
}

enum ActivityLevel: String, Codable, CaseIterable {
    case sedentary = "Sedentary (little or no exercise)"
    case light = "Light (exercise 1-3 days/week)"
    case moderate = "Moderate (exercise 3-5 days/week)"
    case active = "Active (exercise 6-7 days/week)"
    case veryActive = "Very Active (intense exercise daily)"
    
    var multiplier: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .active: return 1.725
        case .veryActive: return 1.9
        }
    }
}

struct Goal: Codable, Identifiable {
    var id: String = UUID().uuidString
    var title: String
    var targetWeight: Double
    var targetDate: Date
    var isCompleted: Bool = false
    var completedDate: Date?
}

struct UserProfile: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String
    var character: Character
    var startingWeight: Double
    var currentWeight: Double
    var goalWeight: Double
    var height: Double
    var activityLevel: ActivityLevel
    var goalDate: Date
    var dateCreated: Date
    var dateUpdated: Date
    
    // Gamification
    var xp: Int = 0
    var level: Int = 1
    var streak: Int = 0
    var longestStreak: Int = 0
    var lastActiveDate: Date = Date()
    var achievements: [String] = []
    var dailyChallengesCompleted: Int = 0
    
    // Multiple goals
    var goals: [Goal] = []
    
    var bmi: Double {
        let heightInMeters = height / 100
        return currentWeight / (heightInMeters * heightInMeters)
    }
    
    var weightToLose: Double {
        return currentWeight - goalWeight
    }
    
    var progressPercentage: Double {
        let totalToLose = startingWeight - goalWeight
        let lostSoFar = startingWeight - currentWeight
        guard totalToLose > 0 else { return 0 }
        return min((lostSoFar / totalToLose) * 100, 100)
    }
    
    var daysRemaining: Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: Date(), to: goalDate).day ?? 0
        return max(0, days)
    }
    
    var recommendedDailyCalories: Double {
        let bmr = 10 * currentWeight + 6.25 * height - 5 * 30 + 5
        return bmr * activityLevel.multiplier
    }
    
    var nextLevelXP: Int {
        return level * 100
    }
    
    init(userId: String, character: Character, startingWeight: Double, currentWeight: Double? = nil, goalWeight: Double, height: Double, activityLevel: ActivityLevel, goalDate: Date) {
        self.id = nil
        self.userId = userId
        self.character = character
        self.startingWeight = startingWeight
        self.currentWeight = currentWeight ?? startingWeight
        self.goalWeight = goalWeight
        self.height = height
        self.activityLevel = activityLevel
        self.goalDate = goalDate
        self.dateCreated = Date()
        self.dateUpdated = Date()
    }
}
