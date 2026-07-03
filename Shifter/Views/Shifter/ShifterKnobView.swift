//
//  ShifterKnobView.swift
//  Shifter
//

import SwiftUI

struct ShifterKnobView: View {
    let isGrinding: Bool
    
    var body: some View {
        ZStack {
            // Deep metal sphere body
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color(red: 0.4, green: 0.4, blue: 0.45),
                            Color(red: 0.15, green: 0.15, blue: 0.18),
                            Color(red: 0.05, green: 0.05, blue: 0.07)
                        ]),
                        center: .init(x: 0.35, y: 0.35),
                        startRadius: 0,
                        endRadius: 30
                    )
                )
                .frame(width: 54, height: 54)
                .shadow(color: Color.black.opacity(0.8), radius: 8, x: 4, y: 6)
            
            // Outer silver rim ring
            Circle()
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.3), Color.black.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
                .frame(width: 54, height: 54)
            
            // Center metal shift-pattern insert plate
            Circle()
                .fill(Color(red: 0.08, green: 0.08, blue: 0.1))
                .frame(width: 32, height: 32)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
            
            // Grind warning glow ring
            if isGrinding {
                Circle()
                    .stroke(Color.red, lineWidth: 3)
                    .frame(width: 56, height: 56)
                    .blur(radius: 2)
            }
            
            // Simple stylized shift lines on knob cap
            VStack(spacing: 2) {
                HStack(spacing: 4) {
                    Text("R 1 3 5").font(.system(size: 6, weight: .bold)).foregroundColor(.white.opacity(0.6))
                }
                Rectangle()
                    .fill(Color.white.opacity(0.3))
                    .frame(width: 18, height: 1)
                HStack(spacing: 4) {
                    Text("  2 4 6").font(.system(size: 6, weight: .bold)).foregroundColor(.white.opacity(0.6))
                }
            }
        }
        .frame(width: 60, height: 60)
    }
}
