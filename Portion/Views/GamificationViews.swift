//
//  GamificationViews.swift
//  Portion
//

import SwiftUI

// MARK: - Confetti Effect
struct ConfettiView: View {
    @State private var animate = false
    let colors: [Color] = [.red, .blue, .green, .yellow, .orange, .purple, .pink]
    
    var body: some View {
        ZStack {
            ForEach(0..<50) { _ in
                ConfettiPiece(color: colors.randomElement()!)
            }
        }
        .onAppear {
            animate = true
        }
    }
}

struct ConfettiPiece: View {
    let color: Color
    @State private var yOffset: CGFloat = -100
    @State private var xOffset: CGFloat = 0
    @State private var rotation: Double = 0
    @State private var opacity: Double = 1
    
    init(color: Color) {
        self.color = color
        _xOffset = State(initialValue: CGFloat.random(in: -200...200))
    }
    
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 10, height: 10)
            .offset(x: xOffset, y: yOffset)
            .rotationEffect(.degrees(rotation))
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeIn(duration: 3)) {
                    yOffset = UIScreen.main.bounds.height + 100
                    rotation = Double.random(in: 0...720)
                    opacity = 0
                }
            }
    }
}

// MARK: - Level Up View
struct LevelUpView: View {
    let level: Int
    @Binding var isPresented: Bool
    
    var body: some View {
        VStack(spacing: 30) {
            Text("🎉")
                .font(.system(size: 100))
                .scaleEffect(isPresented ? 1.2 : 0.5)
                .animation(.spring(response: 0.6, dampingFraction: 0.6), value: isPresented)
            
            VStack(spacing: 10) {
                Text("Level Up!")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(.white)
                
                Text("You reached level \(level)!")
                    .font(.title2)
                    .foregroundStyle(.white.opacity(0.9))
            }
            
            Button("Awesome!") {
                withAnimation {
                    isPresented = false
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(40)
        .background(
            RoundedRectangle(cornerRadius: 30)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3)
                )
        )
        .padding()
    }
}

// MARK: - Achievement Toast
struct AchievementToast: View {
    let achievement: Achievement
    @Binding var isPresented: Bool
    
    var body: some View {
        HStack(spacing: 15) {
            Text(achievement.emoji)
                .font(.system(size: 50))
            
            VStack(alignment: .leading, spacing: 5) {
                Text(achievement.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                
                Text(achievement.description)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
            }
            
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing))
                .shadow(radius: 10)
        )
        .padding()
        .offset(y: isPresented ? 0 : -200)
        .animation(.spring(), value: isPresented)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation {
                    isPresented = false
                }
            }
        }
    }
}

// MARK: - XP Progress Bar
struct XPProgressBar: View {
    let currentXP: Int
    let level: Int
    
    var progress: Double {
        let xpInLevel = currentXP % (level * 100)
        let xpNeeded = level * 100
        return Double(xpInLevel) / Double(xpNeeded)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Level \(level)")
                    .font(.headline)
                    .foregroundStyle(.white)
                
                Spacer()
                
                Text("\(currentXP % (level * 100))/\(level * 100) XP")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(.white.opacity(0.2))
                    
                    RoundedRectangle(cornerRadius: 10)
                        .fill(LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * progress)
                        .animation(.spring(), value: progress)
                }
            }
            .frame(height: 20)
        }
    }
}

// MARK: - Streak Flame
struct StreakView: View {
    let streak: Int
    
    var body: some View {
        HStack(spacing: 8) {
            Text("🔥")
                .font(.title)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("\(streak) Day Streak")
                    .font(.headline)
                
                if streak > 0 {
                    Text("Keep it going!")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(streak > 0 ? Color.orange.opacity(0.2) : Color.gray.opacity(0.1))
        )
    }
}
