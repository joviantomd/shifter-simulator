//
//  ShifterViewModel.swift
//  Shifter
//

import SwiftUI
import Combine

class ShifterViewModel: ObservableObject {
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
    
    // Delegate physics values to DrivetrainPhysics
    var idleRPM: Double {
        DrivetrainPhysics(engine: selectedEngine).idleRPM
    }
    
    var redlineRPM: Double {
        DrivetrainPhysics(engine: selectedEngine).redlineRPM
    }
    
    var maxRPM: Double {
        DrivetrainPhysics(engine: selectedEngine).maxRPM
    }
    
    var maxTachTicks: Int {
        switch selectedEngine {
        case .v8: return 8  // 0 to 7 (7000 RPM max)
        case .v10: return 9 // 0 to 8 (8200 RPM max)
        case .v12: return 10 // 0 to 9 (9500 RPM max - fixes tachometer dial overflow)
        }
    }
    
    // Game Mode State
    @Published var isGameModeActive = false
    @Published var currentScore = 0
    @Published var timeRemaining: Double = 30.0
    @Published var feedbackText = "Pilih Mode Game untuk Memulai!"
    @Published var feedbackColor = Color.white
    @Published var activeChallenge: GearChallenge?
    
    // State to verify that shift actually started from startGear (fixes instant win)
    private var challengeStartedFromStartGear = false
    
    @Published var showExhaustFlash = false
    
    private var timer: AnyCancellable?
    private var grindTimeCounter = 0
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
        
        let isClutchPressed = clutchLevel >= 0.70
        let isNeutral = currentGear == .neutral
        
        if !isNeutral && !isClutchPressed {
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
        HapticManager.shared.starterSolenoidClick()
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
    
    private func startPhysicsLoop() {
        timer = Timer.publish(every: 0.02, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.updatePhysics()
            }
    }
    
    private func updatePhysics() {
        let physics = DrivetrainPhysics(engine: selectedEngine)
        
        if isCranking {
            crankTimeCounter += 1
            let baseCrankRPM = selectedEngine == .v8 ? 180.0 : (selectedEngine == .v10 ? 250.0 : 300.0)
            rpm = baseCrankRPM + Double.random(in: -10...10)
            SoundManager.shared.setRPM(rpm, isGasPressed: false)
            
            if crankTimeCounter % 4 == 0 {
                HapticManager.shared.crankTickHaptic(phase: crankTimeCounter)
            }
            
            if crankTimeCounter >= 35 {
                isCranking = false
                isEngineRunning = true
                SoundManager.shared.setCranking(false)
                SoundManager.shared.startEngineSound()
                
                rpm = 1200.0
                SoundManager.shared.setRPM(rpm, isGasPressed: false)
                
                feedbackText = "Mesin Menyala! Siap untuk berkendara."
                feedbackColor = .green
                HapticManager.shared.successFeedback()
            }
            return
        }
        
        guard isEngineRunning else {
            rpm = 0.0
            boostLevel = 0.0
            isEngineLugging = false
            SoundManager.shared.setLugging(false)
            SoundManager.shared.setTurboBoost(0.0)
            
            let isClutchEngaged = clutchLevel < 0.70 && actualEngagedGear != .neutral
            let dragForce = isClutchEngaged ? 1.8 : 0.18
            
            if speed > 0 {
                speed = max(0, speed - dragForce)
            } else if speed < 0 {
                speed = min(0, speed + dragForce)
            }
            return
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
        
        if isGrinding {
            grindTimeCounter += 1
            if grindTimeCounter % 3 == 0 {
                HapticManager.shared.continuousGrindHaptic()
            }
        } else {
            grindTimeCounter = 0
        }
        
        // 1. Rev-Matching target and evaluation logic
        if clutchLevel >= 0.70 {
            wasClutchDisengaged = true
            if currentGear != .neutral {
                let factor = currentGear.speedFactor
                targetRevMatchRPM = factor != 0 ? (abs(speed) / abs(factor)) * 1000.0 : nil
            } else {
                targetRevMatchRPM = nil
            }
        } else if clutchLevel < 0.70 && wasClutchDisengaged && actualEngagedGear != .neutral {
            wasClutchDisengaged = false
            if let targetRPM = targetRevMatchRPM {
                let rpmDiff = abs(rpm - targetRPM)
                if rpmDiff < 250.0 {
                    currentScore += 5
                    feedbackText = "✨ PERFECT REV-MATCH! (+5 Poin)"
                    feedbackColor = .green
                    HapticManager.shared.successFeedback()
                    triggerExhaustPop()
                } else if rpmDiff < 600.0 {
                    feedbackText = "Rev-Match Bagus."
                    feedbackColor = .cyan
                    HapticManager.shared.gearSelected()
                    triggerExhaustPop()
                } else {
                    feedbackText = "⚠️ SENTAKAN KOPLING! RPM tidak sesuai."
                    feedbackColor = .orange
                    HapticManager.shared.gearGrind()
                    
                    if rpm > targetRPM {
                        speed = min(350.0, speed + 5.0)
                        rpm = max(physics.idleRPM, rpm - 1000.0)
                    } else {
                        speed = max(0.0, speed - 6.0)
                        rpm = min(physics.redlineRPM, rpm + 1000.0)
                    }
                }
            }
            targetRevMatchRPM = nil
        } else if clutchLevel < 0.70 || currentGear == .neutral {
            targetRevMatchRPM = nil
            wasClutchDisengaged = false
        }
        
        // Perform physics step using DrivetrainPhysics
        let input = DrivetrainPhysics.Input(
            rpm: rpm,
            speed: speed,
            gear: actualEngagedGear,
            clutchLevel: clutchLevel,
            gasLevel: gasLevel,
            brakeLevel: brakeLevel,
            boostLevel: boostLevel
        )
        let output = physics.step(input: input)
        
        rpm = output.rpm
        speed = output.speed
        boostLevel = output.boostLevel
        
        // Trigger BOV and exhaust pops on rapid lift off
        if previousGasLevel > 0.5 && gasLevel < 0.15 && boostLevel > 0.3 {
            SoundManager.shared.playBlowOff()
            triggerExhaustPop()
            HapticManager.shared.gearSelected()
            boostLevel = 0.0
        }
        previousGasLevel = gasLevel
        SoundManager.shared.setTurboBoost(boostLevel)
        
        // Sync Lugging state
        if output.isLugging != isEngineLugging {
            isEngineLugging = output.isLugging
            SoundManager.shared.setLugging(output.isLugging)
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
        
        // Check Stall / Money Shift conditions when clutch is engaged under gear load
        let isNeutral = actualEngagedGear == .neutral
        let clutchSlip = clutchLevel >= 0.70 ? 1.0 : (clutchLevel <= 0.20 ? 0.0 : (clutchLevel - 0.20) / 0.50)
        let transitionWeight = isNeutral ? 1.0 : clutchSlip
        
        if !isNeutral && transitionWeight < 1.0 {
            if rpm < 520 {
                stallTimeCounter += 1
                if stallTimeCounter >= physics.stallDelayFrames {
                    triggerStall()
                    return
                }
            } else {
                stallTimeCounter = 0
            }
            
            if rpm > physics.redlineRPM + 800 {
                triggerEngineBlow()
                return
            }
        } else {
            stallTimeCounter = 0
        }
        
        // Continuous Engine Rumble & Clutch Shudder Haptics
        if isEngineRunning && !isMuted {
            let engineFreeRPM = physics.idleRPM + (gasLevel * (physics.redlineRPM - physics.idleRPM))
            
            var clutchShudder: Double = 0.0
            if !isNeutral && clutchSlip > 0.0 && clutchSlip < 1.0 {
                let speedDiff = abs(engineFreeRPM - output.wheelRPM)
                let loadFactor = 1.0 - clutchSlip
                clutchShudder = loadFactor * min(1.0, speedDiff / 1500.0) * 0.55
            }
            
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
            if let challenge = activeChallenge, actualEngagedGear == challenge.startGear {
                challengeStartedFromStartGear = true
            }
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
    
    private var lastCrossingSegmentX: Int = 0
    
    func moveShifter(to proposedPosition: CGPoint) {
        guard !isEngineBlown else { return }
        
        var cx = proposedPosition.x
        var cy = proposedPosition.y
        
        cx = max(-1.0, min(1.0, cx))
        cy = max(-1.0, min(1.0, cy))
        
        var activeColX: CGFloat? = nil
        if abs(shifterPos.y) > 0.2 {
            if abs(shifterPos.x - (-0.9)) < 0.1 { activeColX = -0.9 }
            else if abs(shifterPos.x - (-0.3)) < 0.1 { activeColX = -0.3 }
            else if abs(shifterPos.x - 0.3) < 0.1 { activeColX = 0.3 }
            else if abs(shifterPos.x - 0.9) < 0.1 { activeColX = 0.9 }
        }
        
        let enterWidth: CGFloat = 0.2
        let exitWidth: CGFloat = 0.38
        
        let inRCol = abs(cx - (-0.9)) < (activeColX == -0.9 ? exitWidth : enterWidth)
        let inLeftCol = abs(cx - (-0.3)) < (activeColX == -0.3 ? exitWidth : enterWidth)
        let inCenterCol = abs(cx - 0.3) < (activeColX == 0.3 ? exitWidth : enterWidth)
        let inRightCol = abs(cx - 0.9) < (activeColX == 0.9 ? exitWidth : enterWidth)
        
        let inNeutralRow = abs(cy) < 0.25
        
        if inNeutralRow {
            if isGrinding {
                isGrinding = false
                SoundManager.shared.stopGrinding()
            }
            
            if !inRCol && !inLeftCol && !inCenterCol && !inRightCol {
                cy = 0.0
            }
            
            let currentSegment: Int
            if cx < -0.6 { currentSegment = -3 }
            else if cx < -0.15 { currentSegment = -2 }
            else if cx < 0.15 { currentSegment = -1 }
            else if cx < 0.6 { currentSegment = 1 }
            else { currentSegment = 2 }
            
            if currentSegment != lastCrossingSegmentX {
                HapticManager.shared.gateClick()
                lastCrossingSegmentX = currentSegment
            }
        } else {
            if inRCol {
                cx = -0.9
                cy = max(0.0, cy)
            } else if inLeftCol {
                cx = -0.3
            } else if inCenterCol {
                cx = 0.3
            } else if inRightCol {
                cx = 0.9
            } else {
                cy = 0.0
            }
            
            if clutchLevel < 0.70 && isEngineRunning {
                cy = max(-0.35, min(0.35, cy))
                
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
        
        let detectedGear = detectGear(at: shifterPos)
        
        if detectedGear != currentGear {
            handleGearTransition(to: detectedGear)
        }
    }
    
    private func detectGear(at pos: CGPoint) -> Gear {
        let snapThreshold: CGFloat = 0.75
        
        if pos.y > snapThreshold {
            if pos.x < -0.6 { return .reverse }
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
                triggerExhaustPop()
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
                shifterPos = .zero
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
        
        let randomIndex = Int.random(in: 0..<challengeList.count)
        var chosen = challengeList[randomIndex]
        
        if speed == 0 && chosen.startGear != .first {
            chosen = challengeList[0]
        }
        
        activeChallenge = chosen
        challengeStartedFromStartGear = (actualEngagedGear == chosen.startGear)
        
        feedbackText = "🎯 TANTANGAN: \(chosen.instruction)"
        feedbackColor = .cyan
    }
    
    private func checkChallengeProgress() {
        guard let challenge = activeChallenge else { return }
        
        if challengeStartedFromStartGear && actualEngagedGear == challenge.targetGear && clutchLevel < 0.1 {
            if challenge.targetSpeedRange.contains(speed) {
                currentScore += 10
                feedbackText = "✨ PERFECT SHIFT! +10 Poin."
                feedbackColor = .green
                HapticManager.shared.successFeedback()
                
                challengeStartedFromStartGear = false
                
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
    
    func triggerExhaustPop() {
        SoundManager.shared.triggerExhaustPops()
        withAnimation(.easeOut(duration: 0.05)) {
            showExhaustFlash = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            withAnimation(.easeIn(duration: 0.15)) {
                self?.showExhaustFlash = false
            }
        }
    }
}
