//
//  ContentView.swift
//  Shifter
//

import SwiftUI

struct ContentView: View {
    @StateObject private var model = ShifterViewModel()
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Premium background gradient
                LinearGradient(
                    colors: [
                        Color(red: 0.07, green: 0.07, blue: 0.09),
                        Color(red: 0.02, green: 0.02, blue: 0.03)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Full-Width Top Header Bar (preventing squishing)
                    HStack(spacing: 8) {
                        Image("LogoApp")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 22, height: 22)
                            .cornerRadius(4)
                            .shadow(radius: 2)
                        
                        Text("SHIFTER SIMULATOR")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: .white.opacity(0.15), radius: 4)
                        
                        Spacer()
                        
                        EngineSelectorView(model: model)
                        
                        Spacer()
                        
                        headerControlsView
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 6)
                    
                    if model.isLeftPedalsLayout {
                        // Layout 1: Left Pedals (Clutch, Brake, Gas side-by-side)
                        HStack(spacing: 24) {
                            // Far Left: 3 Pedals
                            HStack(spacing: 8) {
                                PedalView(name: "CLUTCH", activeColor: .cyan, value: $model.clutchLevel, showBitingPoint: true)
                                    .frame(width: 70)
                                PedalView(name: "BRAKE", activeColor: .red, value: $model.brakeLevel)
                                    .frame(width: 70)
                                PedalView(name: "GAS", activeColor: .green, value: $model.gasLevel)
                                    .frame(width: 70)
                            }
                            .padding(.leading, 16)
                            
                            // Center: Dashboard & Ignition Button
                            VStack(spacing: 8) {
                                Spacer(minLength: 0)
                                DashboardView(model: model)
                                    .frame(width: 170)
                                
                                EngineStartStopButton(model: model)
                                    .padding(.top, 4)
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity)
                            
                            // Far Right: Shifter View with Feedback Notification directly above it
                            VStack(spacing: 8) {
                                Text(model.feedbackText)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(model.feedbackColor)
                                    .multilineTextAlignment(.center)
                                    .frame(height: 24)
                                    .animation(.easeInOut(duration: 0.2), value: model.feedbackText)
                                
                                ShifterView(model: model)
                                    .frame(width: 225, height: 225)
                            }
                            .padding(.trailing, 16)
                        }
                        .padding(.vertical, 8)
                    } else {
                        // Layout 2: Split Layout (Default - Ergonomic Game Controller Style!)
                        HStack(spacing: 24) {
                            // Far Left: Clutch
                            PedalView(name: "CLUTCH", activeColor: .cyan, value: $model.clutchLevel, showBitingPoint: true)
                               .frame(width: 72)
                               .padding(.leading, 16)
                            
                            // Center: Dashboard & Ignition Button
                            VStack(spacing: 8) {
                                Spacer(minLength: 0)
                                DashboardView(model: model)
                                    .frame(width: 170)
                                
                                EngineStartStopButton(model: model)
                                    .padding(.top, 4)
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity)
                            
                            // Right-Center: Shifter with Feedback Notification directly above it
                            VStack(spacing: 8) {
                                Text(model.feedbackText)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(model.feedbackColor)
                                    .multilineTextAlignment(.center)
                                    .frame(height: 24)
                                    .animation(.easeInOut(duration: 0.2), value: model.feedbackText)
                                
                                ShifterView(model: model)
                                    .frame(width: 225, height: 225)
                            }
                            
                            // Far Right: Brake & Gas side-by-side
                            HStack(spacing: 8) {
                                PedalView(name: "BRAKE", activeColor: .red, value: $model.brakeLevel)
                                    .frame(width: 70)
                                PedalView(name: "GAS", activeColor: .green, value: $model.gasLevel)
                                    .frame(width: 70)
                            }
                            .padding(.trailing, 16)
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
        }
    }
    
    // Mini layout/sound toggle for Landscape
    private var headerControlsView: some View {
        HStack(spacing: 8) {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.2)) {
                    model.isLeftPedalsLayout.toggle()
                }
            }) {
                Image(systemName: model.isLeftPedalsLayout ? "gamecontroller.fill" : "rectangle.leadinghalf.filled")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.cyan)
                    .padding(6)
                    .background(Color.white.opacity(0.05))
                    .clipShape(Circle())
            }
            
            Button(action: {
                model.isMuted.toggle()
            }) {
                Image(systemName: model.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(model.isMuted ? .red : .cyan)
                    .padding(6)
                    .background(Color.white.opacity(0.05))
                    .clipShape(Circle())
            }
        }
    }
}

#Preview {
    ContentView()
}
