//
//  ShifterModel.swift
//  Shifter
//

import SwiftUI
import Combine

class ShifterModel: ObservableObject {
    // Engine State
    @Published var isEngineRunning = false
    @Published var isStalled = false
    @Published var isEngineBlown = false
    @Published var isCranking = false
    @Published var rpm: Double = 0.0
    @Published var speed: Double = 0.0
    @Published var currentGear: Gear = .neutral
    @Published var actualEngagedGear: Gear = .neutral
    
    @Published var clutchLevel: Double = 0.0
    @Published var gasLevel: Double = 0.0
    @Published var brakeLevel: Double = 0.0
    private var previousGasLevel: Double = 0.0
    
    // Advanced Realism States
    @Published var targetRevMatchRPM: Double? = nil
    @Published var boostLevel: Double = 0.0 // 0.0 to 1.5 BAR
    @Published var isEngineLugging: Bool = false
    @Published var selectedEngine: EngineType = .v10
    private var wasClutchDisengaged: Bool = false
    
    // Shifter physical knob position in normalized coordinate system [-1, 1]
    @Published var shifterPos: CGPoint = .zero
    @Published var isLeftPedalsLayout: Bool = false
    @Published var isGrinding = false
    @Published var isMuted = false {
        didSet {
            SoundManager.shared.isMuted = isMuted
        }
    }
    
    // Physics variables (dynamic based on selected engine)
    var idleRPM: Double {
        switch selectedEngine {
        case .v8: return 800.0
        case .v10: return 900.0
        case .v12: return 1000.0
        }
    }
    
    var redlineRPM: Double {
        switch selectedEngine {
        case .v8: return 6000.0
        case .v10: return 7200.0
        case .v12: return 8500.0
        }
    }
    
    var maxRPM: Double {
        switch selectedEngine {
        case .v8: return 7000.0
        case .v10: return 8200.0
        case .v12: return 9500.0
        }
    }
    
    var maxTachTicks: Int {
        switch selectedEngine {
        case .v8: return 8  // 0 to 7
        case .v10: return 9 // 0 to 8
        case .v12: return 11 // 0 to 10
        }
    }
    
    var engineInertiaUp: Double {
        switch selectedEngine {
        case .v8: return 0.11
        case .v10: return 0.16
        case .v12: return 0.22
        }
    }
    
    var engineInertiaDown: Double {
        switch selectedEngine {
        case .v8: return 0.06
        case .v10: return 0.09
        case .v12: return 0.14
        }
    }
    
    var creepAssistStrength: Double {
        switch selectedEngine {
        case .v8: return 0.32
        case .v10: return 0.24
        case .v12: return 0.17
        }
    }
    
    var stallDelayFrames: Int {
        switch selectedEngine {
        case .v8: return 18
        case .v10: return 12
        case .v12: return 7
        }
    }
    
    // Game Mode State
    @Published var isGameModeActive = false
    @Published var currentScore = 0
    @Published var timeRemaining: Double = 30.0
    @Published var feedbackText = "Pilih Mode Game untuk Memulai!"
    @Published var feedbackColor = Color.white
    @Published var activeChallenge: GearChallenge?
    
    private var timer: AnyCancellable?
    private var gameTimer: AnyCancellable?
    private var grindTimer: AnyCancellable?
    private var luggingHapticCounter = 0
    private var engineHapticCounter = 0
    private var crankTimeCounter = 0
    private var stallTimeCounter = 0
    
    init() {
        startPhysicsLoop()
    }
    
    func startEngine() {
        guard !isEngineBlown && !isEngineRunning && !isCranking else { return }
        
        // Safety lock: Must be in Neutral OR Clutch fully depressed
        let isClutchPressed = clutchLevel >= 0.70
        let isNeutral = currentGear == .neutral
        
        if !isNeutral && !isClutchPressed {
            // Jerk forward, shake, and stall immediately
            speed = max(0.0, speed + 3.0)
            isStalled = true
            isEngineRunning = false
            isCranking = false
            rpm = 0.0
            HapticManager.shared.gearGrind()
            SoundManager.shared.playStall()
            feedbackText = "⚠️ GAGAL START! Tekan kopling atau netralkan gigi."
            feedbackColor = .red
            return
        }
        
        isStalled = false
        isCranking = true
        crankTimeCounter = 0
        rpm = selectedEngine == .v8 ? 180.0 : (selectedEngine == .v10 ? 250.0 : 300.0)
        
        if !isClutchPressed {
            actualEngagedGear = .neutral
            currentGear = .neutral
            shifterPos = .zero
        } else {
            actualEngagedGear = currentGear
        }
        
        SoundManager.shared.setCranking(true)
        SoundManager.shared.setRPM(rpm, isGasPressed: false)
        feedbackText = "Menstarter mesin..."
        feedbackColor = .orange
    }
    
    func stopEngine() {
        isEngineRunning = false
        rpm = 0.0
        speed = 0.0
        SoundManager.shared.stopEngineSound()
    }
    
    func repairEngine() {
        isEngineBlown = false
        isEngineRunning = false
        isStalled = false
        rpm = 0.0
        speed = 0.0
        currentGear = .neutral
        actualEngagedGear = .neutral
        shifterPos = .zero
        feedbackText = "Mesin berhasil diperbaiki! Silakan nyalakan mesin."
        feedbackColor = .green
        HapticManager.shared.successFeedback()
    }
    
    // MARK: - Game Loops
    
    private func startPhysicsLoop() {
        timer = Timer.publish(every: 0.02, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.updatePhysics()
            }
    }
    
    private func updatePhysics() {
        if isCranking {
            crankTimeCounter += 1
            
            // Cranking RPM with minor compression speed fluctuation
            let baseCrankRPM = selectedEngine == .v8 ? 180.0 : (selectedEngine == .v10 ? 250.0 : 300.0)
            rpm = baseCrankRPM + Double.random(in: -10...10)
            SoundManager.shared.setRPM(rpm, isGasPressed: false)
            
            // Rhythmic starter haptic clicks
            if crankTimeCounter % 4 == 0 {
                HapticManager.shared.engineRumbleTick(intensity: 0.45)
            }
            
            if crankTimeCounter >= 35 { // ~0.7 seconds of cranking
                isCranking = false
                isEngineRunning = true
                SoundManager.shared.setCranking(false)
                SoundManager.shared.startEngineSound()
                
                // Flare engine to 1200 RPM, then decay to idle!
                rpm = 1200.0
                SoundManager.shared.setRPM(rpm, isGasPressed: false)
                
                feedbackText = "Mesin Menyala! Siap untuk berkendara."
                feedbackColor = .green
                HapticManager.shared.successFeedback()
            }
            return
        }
        
        guard isEngineRunning else {
            // Slowly coast to stop
            rpm = 0.0
            boostLevel = 0.0
            isEngineLugging = false
            SoundManager.shared.setLugging(false)
            SoundManager.shared.setTurboBoost(0.0)
            
            // Calculate drag based on gear/clutch state (compression braking on dead engine)
            let isClutchEngaged = clutchLevel < 0.70 && actualEngagedGear != .neutral
            let dragForce = isClutchEngaged ? 1.8 : 0.18
            
            if speed > 0 {
                speed = max(0, speed - dragForce)
            } else if speed < 0 {
                speed = min(0, speed + dragForce)
            }
            return
        }
        
        // Apply braking deceleration
        if brakeLevel > 0.0 {
            let brakingForce = brakeLevel * 0.75
            if speed > 0 {
                speed = max(0.0, speed - brakingForce)
            } else if speed < 0 {
                speed = min(0.0, speed + brakingForce)
            }
        }
        
        // Calculate clutch slip coefficient:
        // 1.0 = fully disengaged (slip), 0.0 = fully engaged (locked)
        let clutchSlip: Double
        if clutchLevel >= 0.70 {
            clutchSlip = 1.0
        } else if clutchLevel <= 0.20 {
            clutchSlip = 0.0
        } else {
            clutchSlip = (clutchLevel - 0.20) / 0.50
        }
        
        // 0. Auto-engage gear if user is grinding and then presses the clutch
        if isGrinding && clutchLevel >= 0.70 {
            isGrinding = false
            SoundManager.shared.stopGrinding()
            SoundManager.shared.playClick()
            HapticManager.shared.gearSelected()
            actualEngagedGear = currentGear
            feedbackText = "Kopling ditekan! Gigi \(currentGear) akhirnya masuk secara halus."
            feedbackColor = .green
        }
        
        // 1. Rev-Matching target and evaluation logic
        if clutchLevel >= 0.70 {
            // Clutch fully disengaged: calculate rev-match target if gear is slotted
            wasClutchDisengaged = true
            if currentGear != .neutral {
                let factor = currentGear.speedFactor
                targetRevMatchRPM = factor != 0 ? (abs(speed) / abs(factor)) * 1000.0 : nil
            } else {
                targetRevMatchRPM = nil
            }
        } else if clutchLevel < 0.70 && wasClutchDisengaged && actualEngagedGear != .neutral {
            // Clutch starts to engage: Evaluate match quality
            wasClutchDisengaged = false
            if let targetRPM = targetRevMatchRPM {
                let rpmDiff = abs(rpm - targetRPM)
                if rpmDiff < 250.0 {
                    currentScore += 5
                    feedbackText = "✨ PERFECT REV-MATCH! (+5 Poin)"
                    feedbackColor = .green
                    HapticManager.shared.successFeedback()
                    SoundManager.shared.triggerExhaustPops()
                } else if rpmDiff < 600.0 {
                    feedbackText = "Rev-Match Bagus."
                    feedbackColor = .cyan
                    HapticManager.shared.gearSelected()
                    SoundManager.shared.triggerExhaustPops()
                } else {
                    feedbackText = "⚠️ SENTAKAN KOPLING! RPM tidak sesuai."
                    feedbackColor = .orange
                    HapticManager.shared.gearGrind() // trigger heavier shock
                    
                    // Drivetrain shock: engine spinning faster pulls speed UP, engine spinning slower drags speed DOWN
                    if rpm > targetRPM {
                        // Jerk forward
                        speed = min(350.0, speed + 5.0)
                        rpm = max(idleRPM, rpm - 1000.0)
                    } else {
                        // Jerk backward (engine braking shock)
                        speed = max(0.0, speed - 6.0)
                        rpm = min(redlineRPM, rpm + 1000.0)
                    }
                }
            }
            targetRevMatchRPM = nil
        } else if clutchLevel < 0.70 || currentGear == .neutral {
            targetRevMatchRPM = nil
            wasClutchDisengaged = false
        }
        
        // 2. Turbo Boost and Blow-Off Valve (BOV) logic
        // Accumulate boost pressure above 2000 RPM up to 1.5 BAR based on throttle
        let rpmFactor = max(0.0, (rpm - 2000.0) / 4500.0)
        // Celah 3: boost is cut in neutral to prevent revving boost build-up
        let loadMultiplier = (actualEngagedGear == .neutral) ? 0.15 : 1.0
        let targetBoost = gasLevel * rpmFactor * 1.5 * loadMultiplier
        boostLevel += (targetBoost - boostLevel) * 0.08
        
        // Trigger BOV and exhaust pops on rapid lift off
        if previousGasLevel > 0.5 && gasLevel < 0.15 && boostLevel > 0.3 {
            SoundManager.shared.playBlowOff()
            SoundManager.shared.triggerExhaustPops()
            HapticManager.shared.gearSelected() // soft click/warning
            boostLevel = 0.0
        }
        previousGasLevel = gasLevel
        SoundManager.shared.setTurboBoost(boostLevel)
        
        // 3. Engine Lugging logic
        let isLugging = actualEngagedGear != .neutral && clutchLevel < 0.3 && rpm < 1100.0 && gasLevel > 0.25
        if isLugging != isEngineLugging {
            isEngineLugging = isLugging
            SoundManager.shared.setLugging(isLugging)
        }
        
        if isEngineLugging {
            luggingHapticCounter += 1
            if luggingHapticCounter >= 6 {
                HapticManager.shared.engineLuggingPulse()
                luggingHapticCounter = 0
            }
        } else {
            luggingHapticCounter = 0
        }
        
        let isNeutral = actualEngagedGear == .neutral
        
        // Calculate Auto-Throttle (ECU Idle Governor) to prevent stall under light clutch release
        var effectiveGas = gasLevel
        if !isNeutral && clutchLevel < 0.70 {
            let loadFactor = 1.0 - clutchSlip // 0.0 at fully disengaged, 1.0 at fully engaged
            
            // 1. Proactive Creep Assist: raises RPM slightly as clutch enters bite zone (simulates ECU load helper)
            let proactiveAssist = creepAssistStrength * loadFactor
            
            // 2. Reactive Anti-Stall Assist: kicks in harder if RPM gets dragged down below idle
            var reactiveAssist: Double = 0.0
            if rpm < idleRPM {
                reactiveAssist = min(0.35, (idleRPM - rpm) / 250.0 * loadFactor)
            }
            
            effectiveGas = max(effectiveGas, max(proactiveAssist, reactiveAssist))
        }        // 4. Calculate Engine RPM and Vehicle Speed (Continuous Blending Logic)
        let factor = actualEngagedGear.speedFactor
        let wheelRPM = factor != 0 ? (abs(speed) / abs(factor)) * 1000.0 : 0.0
        let engineFreeRPM = idleRPM + (effectiveGas * (redlineRPM - idleRPM))
        
        // Define blending transition weight: 1.0 = fully disengaged free revving, 0.0 = fully engaged
        let transitionWeight = isNeutral ? 1.0 : clutchSlip
        
        // State A: Free Revving Target & Inertia
        let targetRPM_Free = engineFreeRPM
        let revSpeed_Free = effectiveGas > 0 ? engineInertiaUp : engineInertiaDown
        
        // State B: Slipping/Engaged Target & Inertia
        let blendFactor = sqrt(clutchSlip)
        let targetRPM_Engaged = engineFreeRPM * blendFactor + wheelRPM * (1.0 - blendFactor)
        let revSpeed_Engaged = 0.18
        
        // Blend targets and response speeds continuously
        let finalTargetRPM = targetRPM_Free * transitionWeight + targetRPM_Engaged * (1.0 - transitionWeight)
        let finalRevSpeed = revSpeed_Free * transitionWeight + revSpeed_Engaged * (1.0 - transitionWeight)
        
        rpm += (finalTargetRPM - rpm) * finalRevSpeed
        
        // Limit RPM bounce near redline if pinned
        if rpm > redlineRPM {
            rpm += Double.random(in: -150...50)
            rpm = min(rpm, maxRPM)
        }
        
        // Apply acceleration (torque transfer) & coast friction deceleration
        let coastDecel = 0.1 * transitionWeight
        let slipFactor = 1.0 - clutchSlip
        let speedDifference = engineFreeRPM - wheelRPM
        let torque = slipFactor * (speedDifference / 1000.0)
        
        let gearRatioRawValue = Double(actualEngagedGear.rawValue)
        let gearTorqueFactor = gearRatioRawValue > 0 ? 1.0 / gearRatioRawValue : 1.0
        let acceleration = torque * 0.15 * gearTorqueFactor
        
        if actualEngagedGear == .reverse {
            speed -= acceleration
            speed = max(-30, min(0, speed))
        } else if actualEngagedGear != .neutral {
            speed += acceleration
            speed = max(0, min(350, speed))
        }
        
        if speed > 0 {
            speed = max(0.0, speed - coastDecel)
        } else if speed < 0 {
            speed = min(0.0, speed + coastDecel)
        }
        
        // Check Stall / Money Shift conditions when clutch is engaged under gear load
        if !isNeutral && transitionWeight < 1.0 {
            // Check Stall Condition with delay buffer (gives ECU time to fight and lets player recover)
            if rpm < 520 {
                stallTimeCounter += 1
                if stallTimeCounter >= stallDelayFrames {
                    triggerStall()
                    return
                }
            } else {
                stallTimeCounter = 0
            }
            
            // Check Money Shift / Overrev Engine Blown Condition
            if rpm > redlineRPM + 800 {
                triggerEngineBlow()
                return
            }
        } else {
            stallTimeCounter = 0
        }
        
        // 5. Continuous Engine Rumble & Clutch Shudder Haptics (Vibrations)
        if isEngineRunning && !isMuted {
            let isNeutral = actualEngagedGear == .neutral
            let factor = actualEngagedGear.speedFactor
            let wheelRPM = factor != 0 ? (abs(speed) / abs(factor)) * 1000.0 : 0.0
            let engineFreeRPM = idleRPM + (effectiveGas * (redlineRPM - idleRPM))
            
            // Calculate clutch shudder intensity when slipping under load (speedDiff indicates slip torque)
            var clutchShudder: Double = 0.0
            if !isNeutral && clutchSlip > 0.0 && clutchSlip < 1.0 {
                let speedDiff = abs(engineFreeRPM - wheelRPM)
                let loadFactor = 1.0 - clutchSlip
                clutchShudder = loadFactor * min(1.0, speedDiff / 1500.0) * 0.55
            }
            
            // Speed up haptic ticks when engine is shuddering/lugging
            let shudderReduction = clutchShudder > 0.15 ? 2 : 0
            let rumbleInterval = max(2, Int(12.0 - (rpm / 6500.0) * 9.0) - shudderReduction)
            
            engineHapticCounter += 1
            if engineHapticCounter >= rumbleInterval {
                let baseIntensity = 0.2 + (gasLevel * 0.35)
                let finalIntensity = CGFloat(max(Double(baseIntensity), clutchShudder))
                
                HapticManager.shared.engineRumbleTick(intensity: finalIntensity)
                engineHapticCounter = 0
            }
        } else {
            engineHapticCounter = 0
        }
        
        // Sync Sound Manager
        SoundManager.shared.setEngineType(selectedEngine)
        SoundManager.shared.setRPM(rpm, isGasPressed: gasLevel > 0)
        
        // Monitor active challenge requirements
        if isGameModeActive {
            checkChallengeProgress()
        }
    }
    
    private func triggerStall() {
        isEngineRunning = false
        isStalled = true
        rpm = 0
        speed = 0
        SoundManager.shared.stopEngineSound()
        SoundManager.shared.playStall()
        HapticManager.shared.engineStall()
        
        feedbackText = "⚠️ MESIN MATI (STALL)! Tekan kopling penuh, kembalikan ke N, lalu Start Mesin."
        feedbackColor = .red
    }
    
    private func triggerEngineBlow() {
        isEngineRunning = false
        isEngineBlown = true
        rpm = 0
        speed = 0
        SoundManager.shared.stopEngineSound()
        SoundManager.shared.playStall()
        HapticManager.shared.gearGrind()
        
        feedbackText = "💀 MESIN JEBOL (MONEY SHIFT)! Anda menurunkan gigi terlalu ekstrem."
        feedbackColor = .red
        
        if isGameModeActive {
            endGame(failed: true)
        }
    }
    
    // MARK: - Shifter Position Mapping and Snapping
    
    private var lastCrossingSegmentX: Int = 0 // Prevents rapid detent triggers
    
    func moveShifter(to proposedPosition: CGPoint) {
        guard !isEngineBlown else { return }
        
        var cx = proposedPosition.x
        var cy = proposedPosition.y
        
        // Boundaries
        cx = max(-1.0, min(1.0, cx))
        cy = max(-1.0, min(1.0, cy))
        
        // Determine active column lock based on previous locked position
        var activeColX: CGFloat? = nil
        if abs(shifterPos.y) > 0.2 {
            if abs(shifterPos.x - (-0.9)) < 0.1 { activeColX = -0.9 }
            else if abs(shifterPos.x - (-0.3)) < 0.1 { activeColX = -0.3 }
            else if abs(shifterPos.x - 0.3) < 0.1 { activeColX = 0.3 }
            else if abs(shifterPos.x - 0.9) < 0.1 { activeColX = 0.9 }
        }
        
        // Dynamic snap width based on channel lock (Hysteresis)
        let enterWidth: CGFloat = 0.2
        let exitWidth: CGFloat = 0.38
        
        let inRCol = abs(cx - (-0.9)) < (activeColX == -0.9 ? exitWidth : enterWidth)
        let inLeftCol = abs(cx - (-0.3)) < (activeColX == -0.3 ? exitWidth : enterWidth)
        let inCenterCol = abs(cx - 0.3) < (activeColX == 0.3 ? exitWidth : enterWidth)
        let inRightCol = abs(cx - 0.9) < (activeColX == 0.9 ? exitWidth : enterWidth)
        
        let inNeutralRow = abs(cy) < 0.25
        
        if inNeutralRow {
            // Stop grinding if they pull the shifter back to the neutral alley
            if isGrinding {
                isGrinding = false
                SoundManager.shared.stopGrinding()
            }
            
            // Neutral alley: freely slide x, y stays close to 0
            if !inRCol && !inLeftCol && !inCenterCol && !inRightCol {
                cy = 0.0
            }
            
            // Detent click feedback when crossing gate entry lines on neutral alley
            let currentSegment: Int
            if cx < -0.6 { currentSegment = -3 }      // R Column gate entry
            else if cx < -0.15 { currentSegment = -2 }  // 1-2 Column gate entry
            else if cx < 0.15 { currentSegment = -1 }   // Center zone
            else if cx < 0.6 { currentSegment = 1 }     // 3-4 Column gate entry
            else { currentSegment = 2 }                 // 5-6 Column gate entry
            
            if currentSegment != lastCrossingSegmentX {
                HapticManager.shared.gateClick()
                lastCrossingSegmentX = currentSegment
            }
        } else {
            // In a gate: snap x to the column center line
            if inRCol {
                cx = -0.9
                cy = max(0.0, cy) // Reverse is only UP (down is blocked)
            } else if inLeftCol {
                cx = -0.3
            } else if inCenterCol {
                cx = 0.3
            } else if inRightCol {
                cx = 0.9
            } else {
                // If dragged out of channel, snap back to neutral row
                cy = 0.0
            }
            
            // Shifter Gate Blocking: Block knob from entering slot fully without clutch when engine is running (grinds and resists)
            if clutchLevel < 0.70 && isEngineRunning {
                cy = max(-0.35, min(0.35, cy)) // limit visual lever travel to 35%
                
                if !isGrinding {
                    isGrinding = true
                    SoundManager.shared.startGrinding()
                    HapticManager.shared.gearGrind()
                    feedbackText = "⚙️ CRRRAACK! Kopling belum ditekan! Gigi terblokir."
                    feedbackColor = .red
                }
            }
        }
        
        shifterPos = CGPoint(x: cx, y: cy)
        
        // Detect gear selection based on snapped coordinates
        let detectedGear = detectGear(at: shifterPos)
        
        if detectedGear != currentGear {
            handleGearTransition(to: detectedGear)
        }
    }
    
    private func detectGear(at pos: CGPoint) -> Gear {
        let snapThreshold: CGFloat = 0.75
        
        if pos.y > snapThreshold {
            if pos.x < -0.6 { return .reverse } // Reverse at top-left
            if pos.x >= -0.6 && pos.x < 0.0 { return .first }
            if pos.x >= 0.0 && pos.x < 0.6 { return .third }
            if pos.x >= 0.6 { return .fifth }
        } else if pos.y < -snapThreshold {
            if pos.x >= -0.6 && pos.x < 0.0 { return .second }
            if pos.x >= 0.0 && pos.x < 0.6 { return .fourth }
            if pos.x >= 0.6 { return .sixth }
        }
        return .neutral
    }
    
    private func handleGearTransition(to newGear: Gear) {
        if newGear == .neutral {
            currentGear = .neutral
            actualEngagedGear = .neutral
            isGrinding = false
            SoundManager.shared.stopGrinding()
            SoundManager.shared.playClick()
            HapticManager.shared.shiftNeutral()
            return
        }
        
        if clutchLevel >= 0.70 || !isEngineRunning {
            let isDownshift = currentGear != .neutral && newGear != .neutral && newGear != .reverse && currentGear != .reverse && newGear.rawValue < currentGear.rawValue
            if isDownshift && isEngineRunning {
                SoundManager.shared.triggerExhaustPops()
            }
            
            currentGear = newGear
            actualEngagedGear = newGear
            isGrinding = false
            SoundManager.shared.stopGrinding()
            SoundManager.shared.playClick()
            HapticManager.shared.gearSelected()
            
            if !isEngineRunning {
                feedbackText = "Gigi \(newGear) masuk (Mesin Mati)."
                feedbackColor = .cyan
            } else if isGameModeActive, let challenge = activeChallenge {
                if newGear == challenge.targetGear {
                    feedbackText = "Gigi \(newGear) Masuk! Sekarang lepas kopling secara halus."
                    feedbackColor = .yellow
                }
            }
        } else {
            currentGear = newGear
            actualEngagedGear = .neutral
            isGrinding = true
            SoundManager.shared.startGrinding()
            HapticManager.shared.gearGrind()
            
            feedbackText = "⚙️ CRRRAACK! Kopling belum ditekan! Gigi menolak masuk."
            feedbackColor = .red
        }
    }
    
    func releaseShifter() {
        let targetGear = detectGear(at: shifterPos)
        if targetGear == .neutral {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) {
                shifterPos = .zero // Centering spring!
            }
            currentGear = .neutral
            actualEngagedGear = .neutral
            isGrinding = false
            SoundManager.shared.stopGrinding()
        } else {
            withAnimation(.spring(response: 0.15, dampingFraction: 0.7)) {
                if targetGear == .reverse { shifterPos = CGPoint(x: -0.9, y: 1.0) }
                else if targetGear == .first { shifterPos = CGPoint(x: -0.3, y: 1.0) }
                else if targetGear == .second { shifterPos = CGPoint(x: -0.3, y: -1.0) }
                else if targetGear == .third { shifterPos = CGPoint(x: 0.3, y: 1.0) }
                else if targetGear == .fourth { shifterPos = CGPoint(x: 0.3, y: -1.0) }
                else if targetGear == .fifth { shifterPos = CGPoint(x: 0.9, y: 1.0) }
                else if targetGear == .sixth { shifterPos = CGPoint(x: 0.9, y: -1.0) }
            }
            
            if isGrinding {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                    shifterPos = .zero
                }
                currentGear = .neutral
                actualEngagedGear = .neutral
                isGrinding = false
                SoundManager.shared.stopGrinding()
            }
        }
    }
    
    // MARK: - Game Mode Management
    
    func startGameMode() {
        guard isEngineRunning else {
            feedbackText = "Nyalakan mesin terlebih dahulu!"
            feedbackColor = .orange
            return
        }
        
        isGameModeActive = true
        currentScore = 0
        timeRemaining = 45.0
        generateNextChallenge()
        
        gameTimer = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                self.timeRemaining -= 1.0
                if self.timeRemaining <= 0 {
                    self.endGame(failed: false)
                }
            }
    }
    
    func stopGameMode() {
        isGameModeActive = false
        activeChallenge = nil
        gameTimer?.cancel()
        feedbackText = "Game dihentikan."
        feedbackColor = .white
    }
    
    private func endGame(failed: Bool) {
        isGameModeActive = false
        gameTimer?.cancel()
        activeChallenge = nil
        
        if failed {
            feedbackText = "GAME OVER! Mesin Anda jebol. Skor Akhir: \(currentScore)"
            feedbackColor = .red
        } else {
            feedbackText = "WAKTU HABIS! Skor Akhir Latihan Anda: \(currentScore)"
            feedbackColor = .green
            HapticManager.shared.successFeedback()
        }
    }
    
    private func generateNextChallenge() {
        // Build a random challenge depending on current speed
        let challengeList: [GearChallenge] = [
            GearChallenge(
                type: .upshift,
                startGear: .first,
                targetGear: .second,
                targetSpeedRange: 15.0...25.0,
                instruction: "Naikkan gigi ke 2 (Kecepatan: ~20 km/h)",
                hint: "Gas perlahan ke 20 km/h, tekan kopling penuh, tarik shifter ke 2nd, lepas kopling."
            ),
            GearChallenge(
                type: .upshift,
                startGear: .second,
                targetGear: .third,
                targetSpeedRange: 35.0...48.0,
                instruction: "Lakukan perpindahan gigi: 2 -> 3",
                hint: "Gas hingga 40 km/h, kopling penuh, geser tuas ke Gigi 3."
            ),
            GearChallenge(
                type: .upshift,
                startGear: .third,
                targetGear: .fourth,
                targetSpeedRange: 60.0...75.0,
                instruction: "Naikkan gigi ke 4 (Kecepatan: ~65 km/h)",
                hint: "Gas ke 65 km/h, kopling penuh, tarik lurus ke Gigi 4."
            ),
            GearChallenge(
                type: .upshift,
                startGear: .fourth,
                targetGear: .fifth,
                targetSpeedRange: 95.0...115.0,
                instruction: "Naikkan gigi ke 5 (Kecepatan: ~105 km/h)",
                hint: "Gas ke 105 km/h, kopling penuh, dorong ke kanan atas masuk Gigi 5."
            ),
            GearChallenge(
                type: .upshift,
                startGear: .fifth,
                targetGear: .sixth,
                targetSpeedRange: 150.0...180.0,
                instruction: "Lakukan perpindahan cepat: 5 -> 6 (Kecepatan: ~160 km/h)",
                hint: "Tarik ke kanan bawah masuk Gigi 6 pada kecepatan tinggi."
            ),
            GearChallenge(
                type: .downshift,
                startGear: .sixth,
                targetGear: .fifth,
                targetSpeedRange: 130.0...155.0,
                instruction: "Turunkan Gigi (Downshift): 6 -> 5",
                hint: "Hati-hati, kopling penuh, dorong tuas ke kanan atas. Rev-match gas sedikit."
            ),
            GearChallenge(
                type: .downshift,
                startGear: .fifth,
                targetGear: .fourth,
                targetSpeedRange: 90.0...110.0,
                instruction: "Turunkan Gigi (Downshift): 5 -> 4",
                hint: "Kopling penuh, tarik tuas ke tengah bawah masuk Gigi 4. Beri gas sedikit."
            ),
            GearChallenge(
                type: .downshift,
                startGear: .fourth,
                targetGear: .third,
                targetSpeedRange: 50.0...70.0,
                instruction: "Turunkan Gigi (Downshift): 4 -> 3",
                hint: "Bilas gas sedikit (rev-match) agar masuk ke Gigi 3 secara halus."
            ),
            GearChallenge(
                type: .downshift,
                startGear: .third,
                targetGear: .second,
                targetSpeedRange: 20.0...35.0,
                instruction: "Turunkan Gigi (Downshift): 3 -> 2",
                hint: "Tekan kopling, posisikan tuas ke kiri bawah (Gigi 2). Gas sedikit sebelum lepas kopling."
            )
        ]
        
        // Pick one that matches, or just a random one and set the vehicle state to fit
        let randomIndex = Int.random(in: 0..<challengeList.count)
        let chosen = challengeList[randomIndex]
        activeChallenge = chosen
        
        // Prepare the simulation state slightly for the challenge so it's realistic
        if speed == 0 && chosen.startGear != .first {
            // If they are static, force first gear target instead
            activeChallenge = challengeList[0]
        }
        
        guard let challenge = activeChallenge else { return }
        feedbackText = "🎯 TANTANGAN: \(challenge.instruction)"
        feedbackColor = .cyan
    }
    
    private func checkChallengeProgress() {
        guard let challenge = activeChallenge else { return }
        
        // Validate if they successfully shifted into target gear, released the clutch and are matching speed
        if actualEngagedGear == challenge.targetGear && clutchLevel < 0.1 {
            // Speed within target range?
            if challenge.targetSpeedRange.contains(speed) {
                // Success! Calculate score
                currentScore += 10
                feedbackText = "✨ PERFECT SHIFT! +10 Poin."
                feedbackColor = .green
                HapticManager.shared.successFeedback()
                
                // Load next challenge after short delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                    guard let self = self, self.isGameModeActive else { return }
                    self.generateNextChallenge()
                }
            } else {
                feedbackText = "Gigi pas, tapi kecepatan kurang sesuai! Butuh \(Int(challenge.targetSpeedRange.lowerBound))-\(Int(challenge.targetSpeedRange.upperBound)) km/h."
                feedbackColor = .orange
            }
        }
    }
}
