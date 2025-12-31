//
//  Item.swift
//  Portion
//

import Foundation
import FirebaseFirestore

enum MealCategory: String, Codable, CaseIterable {
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case dinner = "Dinner"
    case snack = "Snack"
    
    var emoji: String {
        switch self {
        case .breakfast: return "🌅"
        case .lunch: return "☀️"
        case .dinner: return "🌙"
        case .snack: return "🍿"
        }
    }
    
    var color: String {
        switch self {
        case .breakfast: return "orange"
        case .lunch: return "yellow"
        case .dinner: return "purple"
        case .snack: return "pink"
        }
    }
}

struct NutritionInfo: Codable {
    var calories: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?
    var fiber: Double?
}

struct Item: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String
    var timestamp: Date
    var photoURLs: [String]
    var localPhotoURLs: [String]
    var notes: String?
    var weight: Double?
    var dateCreated: Date
    
    // Enhanced features
    var category: MealCategory?
    var nutrition: NutritionInfo?
    var xpEarned: Int = 10
    
    init(userId: String, timestamp: Date = Date(), photoURLs: [String] = [], localPhotoURLs: [String] = [], notes: String? = nil, weight: Double? = nil, category: MealCategory? = nil, nutrition: NutritionInfo? = nil) {
        self.id = nil
        self.userId = userId
        self.timestamp = timestamp
        self.photoURLs = photoURLs
        self.localPhotoURLs = localPhotoURLs
        self.notes = notes
        self.weight = weight
        self.dateCreated = Date()
        self.category = category
        self.nutrition = nutrition
    }
}

struct ItemGroup: Identifiable {
    let id = UUID()
    let date: Date
    let items: [Item]
    
    var totalCalories: Double {
        items.compactMap { $0.nutrition?.calories }.reduce(0, +)
    }
    
    var hasWeight: Bool {
        items.contains { $0.weight != nil }
    }
    
    var weight: Double? {
        items.first { $0.weight != nil }?.weight
    }
    
    func items(for category: MealCategory) -> [Item] {
        items.filter { $0.category == category }
    }
}
