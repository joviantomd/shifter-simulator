//
//  HPatternGateGrooves.swift
//  Shifter
//

import SwiftUI

struct HPatternGateGrooves: View {
    let width: CGFloat
    let height: CGFloat
    let maxHRange: CGFloat
    let maxVRange: CGFloat
    
    var body: some View {
        ZStack {
            // Underlay shadow for depth
            hPatternPath
                .stroke(Color.black.opacity(0.8), style: StrokeStyle(lineWidth: 18, lineCap: .round, lineJoin: .round))
                .offset(y: 2)
            
            // Outer silver bezel of the gates
            hPatternPath
                .stroke(
                    LinearGradient(
                        colors: [Color.gray.opacity(0.8), Color(red: 0.15, green: 0.15, blue: 0.18)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round)
                )
            
            // Empty inner channel slot (dark groove)
            hPatternPath
                .stroke(Color.black, style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
        }
    }
    
    private var hPatternPath: Path {
        var path = Path()
        let midX = width / 2.0
        let midY = height / 2.0
        
        // Neutral Horizontal Row
        path.move(to: CGPoint(x: midX - 0.9 * maxHRange, y: midY))
        path.addLine(to: CGPoint(x: midX + 0.9 * maxHRange, y: midY))
        
        // Gate R (Far Left, UP only)
        path.move(to: CGPoint(x: midX - 0.9 * maxHRange, y: midY - maxVRange))
        path.addLine(to: CGPoint(x: midX - 0.9 * maxHRange, y: midY))
        
        // Gate 1 - 2 Column (Left-Center)
        path.move(to: CGPoint(x: midX - 0.3 * maxHRange, y: midY - maxVRange))
        path.addLine(to: CGPoint(x: midX - 0.3 * maxHRange, y: midY + maxVRange))
        
        // Gate 3 - 4 Column (Right-Center)
        path.move(to: CGPoint(x: midX + 0.3 * maxHRange, y: midY - maxVRange))
        path.addLine(to: CGPoint(x: midX + 0.3 * maxHRange, y: midY + maxVRange))
        
        // Gate 5 - 6 Column (Far Right)
        path.move(to: CGPoint(x: midX + 0.9 * maxHRange, y: midY - maxVRange))
        path.addLine(to: CGPoint(x: midX + 0.9 * maxHRange, y: midY + maxVRange))
        
        return path
    }
}
