//
//  GearLabelsOverlay.swift
//  Shifter
//

import SwiftUI

struct GearLabelsOverlay: View {
    let maxHRange: CGFloat
    let maxVRange: CGFloat
    let engagedGear: Gear
    
    var body: some View {
        GeometryReader { geometry in
            let midX = geometry.size.width / 2.0
            let midY = geometry.size.height / 2.0
            
            ZStack {
                labelView("R", active: engagedGear == .reverse)
                    .position(x: midX - 0.9 * maxHRange, y: midY - maxVRange - 20)
                
                labelView("1", active: engagedGear == .first)
                    .position(x: midX - 0.3 * maxHRange, y: midY - maxVRange - 20)
                
                labelView("3", active: engagedGear == .third)
                    .position(x: midX + 0.3 * maxHRange, y: midY - maxVRange - 20)
                
                labelView("5", active: engagedGear == .fifth)
                    .position(x: midX + 0.9 * maxHRange, y: midY - maxVRange - 20)
                
                labelView("2", active: engagedGear == .second)
                    .position(x: midX - 0.3 * maxHRange, y: midY + maxVRange + 20)
                
                labelView("4", active: engagedGear == .fourth)
                    .position(x: midX + 0.3 * maxHRange, y: midY + maxVRange + 20)
                
                labelView("6", active: engagedGear == .sixth)
                    .position(x: midX + 0.9 * maxHRange, y: midY + maxVRange + 20)
            }
        }
    }
    
    private func labelView(_ text: String, active: Bool) -> some View {
        Text(text)
            .font(.system(size: 16, weight: .bold, design: .monospaced))
            .foregroundColor(active ? .cyan : .white.opacity(0.4))
            .shadow(color: active ? .cyan.opacity(0.6) : .clear, radius: 4)
            .scaleEffect(active ? 1.25 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: active)
    }
}
