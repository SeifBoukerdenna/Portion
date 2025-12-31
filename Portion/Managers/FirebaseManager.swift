//
//  FirebaseManager.swift
//  Portion
//
//  Created by Claude on 2025-12-30.
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import FirebaseAuth
import UIKit

class FirebaseManager: ObservableObject {
    static let shared = FirebaseManager()
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    private let auth = Auth.auth()
    
    @Published var currentUserId: String?
    
    private init() {
        // Anonymous auth on init
        signInAnonymously()
    }
    
    // MARK: - Authentication
    func signInAnonymously() {
        auth.signInAnonymously { [weak self] result, error in
            if let error = error {
                print("❌ Anonymous auth failed: \(error.localizedDescription)")
                return
            }
            self?.currentUserId = result?.user.uid
            print("✅ Signed in anonymously: \(result?.user.uid ?? "")")
        }
    }
    
    // MARK: - User Profile Operations
    func saveUserProfile(_ profile: UserProfile) async throws {
        guard let userId = currentUserId else {
            throw NSError(domain: "FirebaseManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "No user logged in"])
        }
        
        var updatedProfile = profile
        updatedProfile.userId = userId
        updatedProfile.dateUpdated = Date()
        
        let docRef = db.collection("users").document(userId)
        try docRef.setData(from: updatedProfile, merge: true)
        print("✅ User profile saved")
    }
    
    func fetchUserProfile() async throws -> UserProfile? {
        guard let userId = currentUserId else { return nil }
        
        let docRef = db.collection("users").document(userId)
        let document = try await docRef.getDocument()
        
        return try document.data(as: UserProfile.self)
    }
    
    func updateWeight(_ weight: Double) async throws {
        guard let userId = currentUserId else { return }
        
        let docRef = db.collection("users").document(userId)
        try await docRef.updateData([
            "currentWeight": weight,
            "dateUpdated": Timestamp(date: Date())
        ])
        print("✅ Weight updated")
    }
    
    // MARK: - Item Operations
    func saveItem(_ item: Item) async throws -> String {
        guard let userId = currentUserId else {
            throw NSError(domain: "FirebaseManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "No user logged in"])
        }
        
        var updatedItem = item
        updatedItem.userId = userId
        
        let docRef = try db.collection("items").addDocument(from: updatedItem)
        print("✅ Item saved with ID: \(docRef.documentID)")
        return docRef.documentID
    }
    
    func fetchItems(limit: Int = 100) async throws -> [Item] {
        guard let userId = currentUserId else { return [] }
        
        let query = db.collection("items")
            .whereField("userId", isEqualTo: userId)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
        
        let snapshot = try await query.getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: Item.self) }
    }
    
    func deleteItem(_ itemId: String) async throws {
        let docRef = db.collection("items").document(itemId)
        try await docRef.delete()
        print("✅ Item deleted")
    }
    
    func updateItem(_ item: Item) async throws {
        guard let itemId = item.id else { return }
        
        let docRef = db.collection("items").document(itemId)
        try docRef.setData(from: item, merge: true)
        print("✅ Item updated")
    }
    
    // MARK: - Photo Upload
    func uploadPhoto(_ image: UIImage, itemId: String) async throws -> String {
        guard let userId = currentUserId else {
            throw NSError(domain: "FirebaseManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "No user logged in"])
        }
        
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw NSError(domain: "FirebaseManager", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to convert image"])
        }
        
        let filename = UUID().uuidString
        let storageRef = storage.reference()
            .child("users")
            .child(userId)
            .child("items")
            .child(itemId)
            .child("\(filename).jpg")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()
        
        print("✅ Photo uploaded: \(downloadURL.absoluteString)")
        return downloadURL.absoluteString
    }
    
    func deletePhoto(url: String) async throws {
        let storageRef = storage.reference(forURL: url)
        try await storageRef.delete()
        print("✅ Photo deleted")
    }
    
    // MARK: - Batch Operations
    func syncLocalItems(_ items: [Item]) async throws {
        for item in items {
            if item.id == nil {
                _ = try await saveItem(item)
            } else {
                try await updateItem(item)
            }
        }
    }
}
