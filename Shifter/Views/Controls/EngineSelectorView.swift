//
//  EngineSelectorView.swift
//  Shifter
//

import SwiftUI

struct EngineSelectorView: View {
    @ObservedObject var model: ShifterViewModel
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(EngineType.allCases) { type in
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) {
                        model.selectedEngine = type
                    }
                    HapticManager.shared.gearSelected() // click haptic
                }) {
                    Text(type.rawValue)
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundColor(model.selectedEngine == type ? .black : .white.opacity(0.6))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(model.selectedEngine == type ? Color.cyan : Color.clear)
                                .shadow(color: model.selectedEngine == type ? .cyan.opacity(0.6) : .clear, radius: 4)
                        )
                }
            }
        }
        .padding(3)
        .background(Color.white.opacity(0.04))
        .cornerRadius(30)
        .overlay(
            RoundedRectangle(cornerRadius: 30)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}
