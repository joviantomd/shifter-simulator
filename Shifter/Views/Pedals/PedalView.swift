//
//  PedalView.swift
//  Shifter
//

import SwiftUI

struct PedalView: View {
    let name: String
    let activeColor: Color
    @Binding var value: Double
    var showBitingPoint: Bool = false
    
    var body: some View {
        VStack(spacing: 6) {
            Text(name)
                .font(.system(size: 9, weight: .black))
                .foregroundColor(.white.opacity(0.5))
            
            ZStack(alignment: .bottom) {
                // Pedal groove background (longer size: 150)
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 0.08, green: 0.08, blue: 0.1))
                    .frame(width: 56, height: 150)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                
                // Biting Point (Friction Zone) highlight for Clutch
                if showBitingPoint {
                    Rectangle()
                        .fill(Color.green.opacity(0.18))
                        .frame(width: 56, height: 150 * 0.50) // Range: 0.20 to 0.70
                        .offset(y: -150 * 0.20)
                        .overlay(
                            Rectangle()
                                .stroke(Color.green.opacity(0.4), lineWidth: 1)
                                .frame(width: 56, height: 150 * 0.50)
                                .offset(y: -150 * 0.20)
                        )
                        .overlay(
                            Text("BITE")
                                .font(.system(size: 8, weight: .black))
                                .foregroundColor(.green.opacity(0.8))
                                .offset(y: -150 * 0.45)
                        )
                }
                
                // Glowing engaged pedal amount
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: [activeColor.opacity(0.9), activeColor],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 56, height: CGFloat(value * 150))
                    .shadow(color: activeColor.opacity(0.5), radius: 5, x: 0, y: -2)
                
                // Tread lines for metal look
                VStack(spacing: 12) {
                    ForEach(0..<8) { _ in
                        Rectangle()
                            .fill(Color.white.opacity(0.15))
                            .frame(width: 38, height: 2)
                    }
                }
                .padding(.bottom, 20)
            }
            .frame(width: 75, height: 160) // Extended Touch Hitbox Boundary (longer size)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gestureValue in
                        let pedalHeight: CGFloat = 160.0
                        let dragY = gestureValue.location.y
                        // Map touch coordinate to 0.0 (bottom) ... 1.0 (top)
                        let percentage = 1.0 - (dragY / pedalHeight)
                        self.value = max(0.0, min(1.0, Double(percentage)))
                    }
                    .onEnded { _ in
                        withAnimation(.easeOut(duration: 0.2)) {
                            self.value = 0.0
                        }
                    }
            )
        }
    }
}
