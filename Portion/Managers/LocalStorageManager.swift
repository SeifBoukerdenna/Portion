//
//  LocalStorageManager.swift
//  Portion
//
//  Created by Claude on 2025-12-30.
//

import Foundation
import UIKit

class LocalStorageManager {
    static let shared = LocalStorageManager()
    
    private let userDefaultsKey = "userProfile"
    private let itemsKey = "localItems"
    private let photosDirectory = "SavedPhotos"
    
    private init() {
        createPhotosDirectory()
    }
    
    // MARK: - User Profile
    func saveUserProfile(_ profile: UserProfile) {
        if let encoded = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
            print("✅ User profile saved locally")
        }
    }
    
    func loadUserProfile() -> UserProfile? {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let profile = try? JSONDecoder().decode(UserProfile.self, from: data) else {
            return nil
        }
        return profile
    }
    
    func deleteUserProfile() {
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
    }
    
    // MARK: - Items
    func saveItems(_ items: [Item]) {
        if let encoded = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(encoded, forKey: itemsKey)
            print("✅ \(items.count) items saved locally")
        }
    }
    
    func loadItems() -> [Item] {
        guard let data = UserDefaults.standard.data(forKey: itemsKey),
              let items = try? JSONDecoder().decode([Item].self, from: data) else {
            return []
        }
        return items
    }
    
    func addItem(_ item: Item) {
        var items = loadItems()
        items.append(item)
        saveItems(items)
    }
    
    func updateItem(_ item: Item) {
        var items = loadItems()
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
            saveItems(items)
        }
    }
    
    func deleteItem(_ itemId: String) {
        var items = loadItems()
        items.removeAll { $0.id == itemId }
        saveItems(items)
    }
    
    // MARK: - Photos
    private func createPhotosDirectory() {
        let fileManager = FileManager.default
        if let documentsPath = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first {
            let photosPath = documentsPath.appendingPathComponent(photosDirectory)
            if !fileManager.fileExists(atPath: photosPath.path) {
                try? fileManager.createDirectory(at: photosPath, withIntermediateDirectories: true)
            }
        }
    }
    
    func savePhoto(_ image: UIImage) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        
        let filename = UUID().uuidString + ".jpg"
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let filePath = documentsPath
                .appendingPathComponent(photosDirectory)
                .appendingPathComponent(filename)
            
            do {
                try data.write(to: filePath)
                print("✅ Photo saved locally: \(filename)")
                return filePath.path
            } catch {
                print("❌ Error saving photo: \(error)")
                return nil
            }
        }
        return nil
    }
    
    func loadPhoto(path: String) -> UIImage? {
        return UIImage(contentsOfFile: path)
    }
    
    func deletePhoto(path: String) {
        let fileManager = FileManager.default
        do {
            try fileManager.removeItem(atPath: path)
            print("✅ Photo deleted locally")
        } catch {
            print("❌ Error deleting photo: \(error)")
        }
    }
    
    // MARK: - Sync Status
    func markItemAsSynced(_ itemId: String) {
        var items = loadItems()
        if let index = items.firstIndex(where: { $0.id == itemId }) {
            items[index].dateCreated = Date() // Update timestamp
            saveItems(items)
        }
    }
    
    func getUnsyncedItems() -> [Item] {
        return loadItems().filter { $0.id == nil }
    }
}
