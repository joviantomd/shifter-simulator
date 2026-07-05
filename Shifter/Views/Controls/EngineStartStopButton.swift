//
//  EngineStartStopButton.swift
//  Shifter
//

import SwiftUI

struct EngineStartStopButton: View {
    @ObservedObject var model: ShifterViewModel
    
    var body: some View {
        Button(action: {
            if model.isEngineBlown {
                model.repairEngine()
            } else if model.isEngineRunning {
                model.stopEngine()
            } else {
                model.startEngine()
            }
        }) {
            ZStack {
                // Outer chrome bezel
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.gray, Color(red: 0.2, green: 0.2, blue: 0.22), .black],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 68, height: 68)
                    .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 3)
                
                // Inner button body
                Circle()
                    .fill(
                        RadialGradient(
                            gradient: Gradient(colors: [
                                model.isEngineBlown ? Color.orange : (model.isEngineRunning ? Color.red : Color(red: 0.35, green: 0.05, blue: 0.05)),
                                model.isEngineBlown ? Color(red: 0.2, green: 0.1, blue: 0.0) : Color(red: 0.15, green: 0.02, blue: 0.02)
                            ]),
                            center: .center,
                            startRadius: 0,
                            endRadius: 30
                        )
                    )
                    .frame(width: 60, height: 60)
                    .overlay(
                        Circle()
                            .stroke(
                                model.isEngineBlown ? Color.orange.opacity(0.8) : (model.isEngineRunning ? Color.red.opacity(0.8) : Color.red.opacity(0.2)),
                                lineWidth: 1.5
                            )
                    )
                    .shadow(color: model.isEngineBlown ? Color.orange.opacity(0.8) : (model.isEngineRunning ? Color.red.opacity(0.8) : Color.clear), radius: 8)
                
                // Labels
                VStack(spacing: 2) {
                    if model.isEngineBlown {
                        Text("REBUILD")
                            .font(.system(size: 9, weight: .black))
                            .foregroundColor(.white)
                        Text("ENGINE")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.white.opacity(0.7))
                    } else {
                        Text(model.isEngineRunning ? "STOP" : "START")
                            .font(.system(size: 10, weight: .black))
                            .foregroundColor(.white)
                        Text("ENGINE")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
            }
        }
    }
}
