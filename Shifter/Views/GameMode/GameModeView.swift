//
//  GameModeView.swift
//  Shifter
//

import SwiftUI

struct GameModeView: View {
    @ObservedObject var model: ShifterViewModel
    var isLandscape: Bool = false
    
    var body: some View {
        VStack(spacing: isLandscape ? 4 : 12) {
            if model.isGameModeActive {
                // Game Active Panel
                VStack(spacing: isLandscape ? 4 : 10) {
                    HStack {
                        // Score
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SKOR")
                                .font(.system(size: isLandscape ? 8 : 10, weight: .bold))
                                .foregroundColor(.white.opacity(0.5))
                            Text("\(model.currentScore)")
                                .font(.system(size: isLandscape ? 18 : 24, weight: .black, design: .monospaced))
                                .foregroundColor(.green)
                                .shadow(color: .green.opacity(0.3), radius: 5)
                        }
                        
                        Spacer()
                        
                        // Timer countdown
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("SISA WAKTU")
                                .font(.system(size: isLandscape ? 8 : 10, weight: .bold))
                                .foregroundColor(.white.opacity(0.5))
                            Text(String(format: "%.0f s", model.timeRemaining))
                                .font(.system(size: isLandscape ? 18 : 24, weight: .black, design: .monospaced))
                                .foregroundColor(model.timeRemaining < 10 ? .red : .yellow)
                                .shadow(color: (model.timeRemaining < 10 ? Color.red : Color.yellow).opacity(0.3), radius: 5)
                        }
                    }
                    
                    // Time Progress bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.1))
                                .frame(height: isLandscape ? 4 : 6)
                            Capsule()
                                .fill(model.timeRemaining < 10 ? Color.red : Color.yellow)
                                .frame(width: max(0, geo.size.width * CGFloat(model.timeRemaining / 45.0)), height: isLandscape ? 4 : 6)
                                .shadow(color: (model.timeRemaining < 10 ? Color.red : Color.yellow).opacity(0.5), radius: 3)
                        }
                    }
                    .frame(height: isLandscape ? 4 : 6)
                    
                    Divider().background(Color.white.opacity(0.15))
                    
                    if let challenge = model.activeChallenge {
                        // Instruction panel
                        VStack(spacing: isLandscape ? 2 : 6) {
                            Text("PERINTAH")
                                .font(.system(size: isLandscape ? 8 : 9, weight: .black))
                                .foregroundColor(.cyan)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(Color.cyan.opacity(0.15))
                                .cornerRadius(3)
                            
                            Text(challenge.instruction)
                                .font(.system(size: isLandscape ? 13 : 16, weight: .bold))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 2)
                            
                            if !isLandscape {
                                Text(challenge.hint)
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.5))
                                    .multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.horizontal, 8)
                                    .padding(.top, 2)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    
                    Button(action: {
                        model.stopGameMode()
                    }) {
                        Text("Hentikan Game")
                            .font(.system(size: isLandscape ? 10 : 12, weight: .bold))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Color.red.opacity(0.2))
                            .cornerRadius(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.red.opacity(0.4), lineWidth: 1)
                            )
                    }
                }
                .padding(isLandscape ? 8 : 16)
                .background(Color.white.opacity(0.04))
                .cornerRadius(isLandscape ? 10 : 16)
                .overlay(
                    RoundedRectangle(cornerRadius: isLandscape ? 10 : 16)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
                .transition(.opacity.combined(with: .scale))
            } else {
                // Game Inactive Panel
                VStack(spacing: isLandscape ? 8 : 12) {
                    Text("🏁 TANTANGAN SHIFT")
                        .font(.system(size: isLandscape ? 12 : 14, weight: .bold))
                        .foregroundColor(.white)
                    
                    if !isLandscape {
                        Text("Latih kecepatan refleks perpindahan gigi dan kehalusan melepaskan kopling dalam waktu 45 detik!")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }
                    
                    Button(action: {
                        withAnimation {
                            model.startGameMode()
                        }
                    }) {
                        Text("MULAI TANTANGAN")
                            .font(.system(size: isLandscape ? 11 : 14, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, isLandscape ? 20 : 32)
                            .padding(.vertical, isLandscape ? 8 : 12)
                            .background(
                                LinearGradient(
                                    colors: [.cyan, .blue],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .cornerRadius(isLandscape ? 8 : 12)
                            .shadow(color: .cyan.opacity(0.4), radius: 6, x: 0, y: 3)
                    }
                }
                .padding(isLandscape ? 10 : 16)
                .background(Color.white.opacity(0.02))
                .cornerRadius(isLandscape ? 10 : 16)
                .overlay(
                    RoundedRectangle(cornerRadius: isLandscape ? 10 : 16)
                        .stroke(Color.white.opacity(0.05), lineWidth: 1)
                )
            }
        }
        .padding(.horizontal, isLandscape ? 0 : 20)
    }
}

#Preview {
    ZStack {
        Color.black.edgesIgnoringSafeArea(.all)
        let m = ShifterViewModel()
        GameModeView(model: m, isLandscape: true)
            .onAppear {
                m.isEngineRunning = true
            }
    }
}
