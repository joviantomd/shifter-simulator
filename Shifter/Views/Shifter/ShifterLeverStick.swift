//
//  ShifterLeverStick.swift
//  Shifter
//

import SwiftUI

struct ShifterLeverStick: View {
    let knobX: CGFloat
    let knobY: CGFloat
    let width: CGFloat
    let height: CGFloat
    
    var body: some View {
        Path { path in
            let midX = width / 2.0
            let midY = height / 2.0
            path.move(to: CGPoint(x: midX, y: midY))
            path.addLine(to: CGPoint(x: midX + knobX, y: midY + knobY))
        }
        .stroke(
            LinearGradient(
                colors: [.gray, .white, .black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            style: StrokeStyle(lineWidth: 6, lineCap: .round)
        )
        .shadow(color: .black.opacity(0.5), radius: 3, x: 2, y: 2)
    }
}
