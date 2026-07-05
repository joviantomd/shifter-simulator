//
//  ShifterView.swift
//  Shifter
//

import SwiftUI

struct ShifterView: View {
    @ObservedObject var model: ShifterViewModel
    
    @State private var dragStartPos: CGPoint = .zero
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            
            // Max travel range in pixels from center
            let maxHRange = width * 0.35
            let maxVRange = height * 0.35
            
            // Grinding vibration offsets
            let grindX = model.isGrinding ? CGFloat.random(in: -3.0...3.0) : 0.0
            let grindY = model.isGrinding ? CGFloat.random(in: -3.0...3.0) : 0.0
            
            ZStack {
                // Outer bezel plate
                RoundedRectangle(cornerRadius: 30)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.15, green: 0.15, blue: 0.18), Color(red: 0.08, green: 0.08, blue: 0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 30)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1.5)
                    )
                    .shadow(color: Color.black.opacity(0.6), radius: 10, x: 0, y: 5)
                
                // Draw H-pattern channel grooves
                HPatternGateGrooves(width: width, height: height, maxHRange: maxHRange, maxVRange: maxVRange)
                
                // Gear Labels at gate positions
                GearLabelsOverlay(maxHRange: maxHRange, maxVRange: maxVRange, engagedGear: model.actualEngagedGear)
                
                // Shifter Knob Lever/Rod (Visual wire representing the metal stick underneath the knob)
                ShifterLeverStick(
                    knobX: model.shifterPos.x * maxHRange + grindX,
                    knobY: -model.shifterPos.y * maxVRange + grindY,
                    width: width,
                    height: height
                )
                
                // Interactive Shifter Knob
                ShifterKnobView(isGrinding: model.isGrinding)
                    .offset(x: model.shifterPos.x * maxHRange + grindX, y: -model.shifterPos.y * maxVRange + grindY)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if dragStartPos == .zero {
                                    dragStartPos = model.shifterPos
                                }
                                // Scale delta back to normalized -1 to 1 coordinates
                                let normDeltaX = value.translation.width / maxHRange
                                let normDeltaY = -value.translation.height / maxVRange
                                
                                let proposedX = dragStartPos.x + normDeltaX
                                let proposedY = dragStartPos.y + normDeltaY
                                
                                model.moveShifter(to: CGPoint(x: proposedX, y: proposedY))
                            }
                            .onEnded { _ in
                                dragStartPos = .zero
                                model.releaseShifter()
                            }
                    )
            }
        }
        .aspectRatio(1.0, contentMode: .fit)
        .padding(.horizontal, 20)
    }
}

#Preview {
    ZStack {
        Color.black.edgesIgnoringSafeArea(.all)
        ShifterView(model: ShifterViewModel())
            .frame(width: 300, height: 300)
    }
}
