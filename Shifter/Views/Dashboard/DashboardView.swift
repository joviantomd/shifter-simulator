//
//  DashboardView.swift
//  Shifter
//

import SwiftUI
import Combine

struct DashboardView: View {
    @ObservedObject var model: ShifterViewModel
    
    @State private var flashState = false
    private let flashTimer = Timer.publish(every: 0.08, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack(spacing: 6) {
            // Shift Lights Indicator (F1-Style)
            HStack(spacing: 5) {
                ForEach(0..<7) { index in
                    Circle()
                        .fill(shiftLightColor(for: index))
                        .frame(width: 7, height: 7)
                        .shadow(color: shiftLightColor(for: index).opacity(isShiftLightActive(for: index) ? 0.8 : 0.0), radius: isShiftLightActive(for: index) ? 3 : 0)
                }
            }
            .padding(.bottom, 2)
            .onReceive(flashTimer) { _ in
                flashState.toggle()
            }
            
            // Main RPM Gauge and Speedometer
            ZStack {
                // Background radial flame flash for exhaust pops
                if model.showExhaustFlash {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.orange.opacity(0.45), Color.red.opacity(0.2), Color.clear],
                                center: .center,
                                startRadius: 15,
                                endRadius: 85
                            )
                        )
                        .frame(width: 170, height: 170)
                        .blur(radius: 4)
                        .transition(.opacity)
                }
                
                // Carbon-textured circular background
                Circle()
                    .fill(Color(red: 0.1, green: 0.1, blue: 0.12))
                    .frame(width: 170, height: 170)
                    .shadow(color: Color.black.opacity(0.8), radius: 8, x: 0, y: 4)
                    .overlay(
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.15), Color.clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    )
                
                // RPM Dial background track (static solid line)
                Circle()
                    .trim(from: 0.0, to: 0.75)
                    .stroke(Color.white.opacity(0.08), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(135))
                    .frame(width: 145, height: 145)
                
                // Redline arc (dynamically scaled to engine specs)
                Circle()
                    .trim(from: CGFloat((model.redlineRPM / model.maxRPM) * 0.75), to: 0.75)
                    .stroke(
                        Color.red.opacity(0.85),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(135))
                    .frame(width: 145, height: 145)
                
                // Dynamic RPM Sweep Arc (Solid Cyan)
                Circle()
                    .trim(from: 0.0, to: rpmSweepFraction)
                    .stroke(
                        Color.cyan,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(135))
                    .frame(width: 145, height: 145)
                    .animation(.interactiveSpring(response: 0.20, dampingFraction: 0.85, blendDuration: 0.05), value: model.rpm)
                
                // Speed & Gear Digital Info (Center)
                VStack(spacing: 2) {
                    // Gear indicator (Giant sporty letter)
                    Text(model.actualEngagedGear.description)
                        .font(.system(size: 50, weight: .black, design: .monospaced))
                        .foregroundStyle(gearColor)
                        .shadow(color: gearColor.opacity(0.5), radius: 8)
                        .scaleEffect(model.isGrinding ? 1.15 : 1.0)
                        .animation(.spring(response: 0.2, dampingFraction: 0.5), value: model.actualEngagedGear)
                        .padding(.top, 4)
                        
                    // Digital Speedometer (Speed and unit side-by-side)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(Int(abs(model.speed)))")
                            .font(.system(size: 24, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                        
                        Text("km/h")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    .padding(.bottom, -1)
                    
                    // RPM digital indicator below the speed
                    Text("\(Int(model.rpm)) RPM")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundColor(.cyan)
                    
                    // Turbo Boost pressure digital gauge
                    if model.boostLevel > 0.05 {
                        HStack(spacing: 3) {
                            Image(systemName: "gauge.with.needle.fill")
                                .font(.system(size: 10))
                            Text(String(format: "%.1f BAR", model.boostLevel))
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                        }
                        .foregroundColor(.orange)
                        .shadow(color: .orange.opacity(0.6), radius: 3)
                        .transition(.opacity.combined(with: .scale))
                        .animation(.easeInOut(duration: 0.15), value: model.boostLevel)
                    } else {
                        Spacer()
                            .frame(height: 10)
                    }
                }
                
                // Tachometer Number Markings (simplified)
                ForEach(0..<model.maxTachTicks, id: \.self) { i in
                    Text("\(i)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(Double(i * 1000) >= model.redlineRPM ? .red : .white.opacity(0.6))
                        .position(tickPosition(for: Double(i * 1000), size: 170))
                }
                
                // Dynamic Rev-Match Target Indicator Dot
                if let targetRPM = model.targetRevMatchRPM, targetRPM > 800.0, targetRPM < model.maxRPM {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                        .shadow(color: .green, radius: 4)
                        .position(tickPosition(for: targetRPM, size: 170))
                        .transition(.opacity.combined(with: .scale))
                        .animation(.spring(response: 0.25, dampingFraction: 0.6), value: targetRPM)
                }
            }
            .frame(width: 170, height: 170)
            .offset(x: model.isGrinding ? CGFloat.random(in: -2.5...2.5) : 0, y: model.isGrinding ? CGFloat.random(in: -2.5...2.5) : 0)
            .opacity(model.isCranking ? (flashState ? 0.35 : 0.75) : 1.0)
            
            // Warnings & Messages Overlay
            HStack(spacing: 6) {
                warningBadge(text: "STALL", isActive: model.isStalled, color: .orange)
                warningBadge(text: "GRIND", isActive: model.isGrinding, color: .red)
                warningBadge(text: "BLOWN", isActive: model.isEngineBlown, color: .red)
                warningBadge(text: "🔥 POP", isActive: model.showExhaustFlash, color: .orange)
            }
        }
    }
    
    // Helpers
    private var rpmSweepFraction: CGFloat {
        // Sweep ranges from 0 RPM (0.0 fraction) to 7500 RPM (0.75 fraction of circle sweep)
        let maxAngleFraction = 0.75
        let fraction = model.rpm / model.maxRPM
        return CGFloat(min(1.0, max(0.0, fraction)) * maxAngleFraction)
    }
    
    private var gearColor: Color {
        if model.isGrinding { return .red }
        if model.isEngineBlown { return .gray }
        switch model.actualEngagedGear {
        case .neutral: return .white.opacity(0.8)
        case .reverse: return .orange
        default: return .cyan
        }
    }
    
    private func warningBadge(text: String, isActive: Bool, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .black))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(isActive ? color : Color.white.opacity(0.04))
            .foregroundColor(isActive ? .black : Color.white.opacity(0.15))
            .cornerRadius(4)
            .shadow(color: isActive ? color.opacity(0.5) : Color.clear, radius: 3)
            .scaleEffect(isActive ? 1.03 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: isActive)
    }
    
    private func tickPosition(for rpmValue: Double, size: CGFloat) -> CGPoint {
        // Match the layout coordinates: sweep starts from 135 deg to 405 deg.
        let startAngle = 135.0
        let sweepAngle = 270.0
        let fraction = rpmValue / model.maxRPM
        let angle = startAngle + (fraction * sweepAngle)
        let radians = angle * .pi / 180.0
        
        let radius = size / 2.0 - 28.0
        let x = size / 2.0 + radius * CGFloat(cos(radians))
        let y = size / 2.0 + radius * CGFloat(sin(radians))
        
        return CGPoint(x: x, y: y)
    }
    
    private func isShiftLightActive(for index: Int) -> Bool {
        let redline = model.redlineRPM
        let currentRPM = model.rpm
        
        switch index {
        case 0: return currentRPM >= redline * 0.70
        case 1: return currentRPM >= redline * 0.78
        case 2: return currentRPM >= redline * 0.85
        case 3: return currentRPM >= redline * 0.90
        case 4: return currentRPM >= redline * 0.94
        case 5:
            if currentRPM >= redline * 0.97 {
                return currentRPM >= redline * 0.99 ? flashState : true
            }
            return false
        case 6:
            if currentRPM >= redline * 0.99 {
                return flashState
            }
            return false
        default:
            return false
        }
    }
    
    private func shiftLightColor(for index: Int) -> Color {
        let active = isShiftLightActive(for: index)
        if !active {
            switch index {
            case 0, 1: return Color.green.opacity(0.12)
            case 2, 3, 4: return Color.yellow.opacity(0.12)
            default: return Color.red.opacity(0.12)
            }
        }
        
        switch index {
        case 0, 1: return Color.green
        case 2, 3, 4: return Color.yellow
        default: return Color.red
        }
    }
}

#Preview {
    ZStack {
        Color.black.edgesIgnoringSafeArea(.all)
        DashboardView(model: ShifterViewModel())
    }
}
