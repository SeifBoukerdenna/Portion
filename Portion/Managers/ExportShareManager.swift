//
//  ExportShareManager.swift
//  Portion
//

import Foundation
import UIKit
import SwiftUI

class ExportShareManager {
    static let shared = ExportShareManager()
    
    private init() {}
    
    // Export to CSV
    func exportToCSV(profile: UserProfile, items: [Item]) -> URL? {
        var csvString = "Date,Category,Calories,Protein,Carbs,Fat,Weight,Notes\n"
        
        for item in items.sorted(by: { $0.timestamp > $1.timestamp }) {
            let date = item.timestamp.formatted(date: .numeric, time: .omitted)
            let category = item.category?.rawValue ?? ""
            let calories = item.nutrition?.calories?.description ?? ""
            let protein = item.nutrition?.protein?.description ?? ""
            let carbs = item.nutrition?.carbs?.description ?? ""
            let fat = item.nutrition?.fat?.description ?? ""
            let weight = item.weight?.description ?? ""
            let notes = item.notes?.replacingOccurrences(of: ",", with: ";") ?? ""
            
            csvString += "\(date),\(category),\(calories),\(protein),\(carbs),\(fat),\(weight),\(notes)\n"
        }
        
        let fileName = "portion_export_\(Date().formatted(date: .numeric, time: .omitted)).csv"
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        do {
            try csvString.write(to: path, atomically: true, encoding: .utf8)
            return path
        } catch {
            print("Error exporting CSV: \(error)")
            return nil
        }
    }
    
    // Export to JSON
    func exportToJSON(profile: UserProfile, items: [Item]) -> URL? {
        let exportData = ExportData(profile: profile, items: items, exportDate: Date())
        
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            encoder.dateEncodingStrategy = .iso8601
            let jsonData = try encoder.encode(exportData)
            
            let fileName = "portion_backup_\(Date().formatted(date: .numeric, time: .omitted)).json"
            let path = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
            
            try jsonData.write(to: path)
            return path
        } catch {
            print("Error exporting JSON: \(error)")
            return nil
        }
    }
    
    // Generate share image
    func generateProgressImage(profile: UserProfile) -> UIImage? {
        let size = CGSize(width: 800, height: 1000)
        let renderer = UIGraphicsImageRenderer(size: size)
        
        return renderer.image { context in
            // Background gradient
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                    colors: [UIColor.systemBlue.cgColor, UIColor.systemPurple.cgColor] as CFArray,
                                    locations: [0, 1])!
            context.cgContext.drawLinearGradient(gradient,
                                                start: CGPoint(x: 0, y: 0),
                                                end: CGPoint(x: 0, y: size.height),
                                                options: [])
            
            // Character emoji
            let emojiFont = UIFont.systemFont(ofSize: 120)
            let emoji = profile.character.emoji as NSString
            let emojiSize = emoji.size(withAttributes: [.font: emojiFont])
            emoji.draw(at: CGPoint(x: (size.width - emojiSize.width) / 2, y: 100),
                      withAttributes: [.font: emojiFont])
            
            // Progress text
            let titleFont = UIFont.boldSystemFont(ofSize: 48)
            let title = "My Progress" as NSString
            let titleSize = title.size(withAttributes: [.font: titleFont, .foregroundColor: UIColor.white])
            title.draw(at: CGPoint(x: (size.width - titleSize.width) / 2, y: 280),
                      withAttributes: [.font: titleFont, .foregroundColor: UIColor.white])
            
            // Stats
            let statsFont = UIFont.systemFont(ofSize: 36)
            let stats = [
                "Level \(profile.level) 🌟",
                "\(Int(profile.progressPercentage))% Complete 🎯",
                "\(profile.streak) Day Streak 🔥",
                "\(profile.xp) XP ⭐️"
            ]
            
            var yPos: CGFloat = 400
            for stat in stats {
                let statString = stat as NSString
                let statSize = statString.size(withAttributes: [.font: statsFont, .foregroundColor: UIColor.white])
                statString.draw(at: CGPoint(x: (size.width - statSize.width) / 2, y: yPos),
                              withAttributes: [.font: statsFont, .foregroundColor: UIColor.white])
                yPos += 80
            }
            
            // Footer
            let footerFont = UIFont.systemFont(ofSize: 24)
            let footer = "Powered by Portion" as NSString
            let footerSize = footer.size(withAttributes: [.font: footerFont, .foregroundColor: UIColor.white.withAlphaComponent(0.7)])
            footer.draw(at: CGPoint(x: (size.width - footerSize.width) / 2, y: 880),
                       withAttributes: [.font: footerFont, .foregroundColor: UIColor.white.withAlphaComponent(0.7)])
        }
    }
}

struct ExportData: Codable {
    let profile: UserProfile
    let items: [Item]
    let exportDate: Date
}
