//
//  DrivetrainPhysics.swift
//  Shifter
//

import Foundation

struct DrivetrainPhysics {
    let engine: EngineType
    
    // Physics variables based on selected engine
    var idleRPM: Double {
        switch engine {
        case .v8: return 800.0
        case .v10: return 900.0
        case .v12: return 1000.0
        }
    }
    
    var redlineRPM: Double {
        switch engine {
        case .v8: return 6000.0
        case .v10: return 7200.0
        case .v12: return 8500.0
        }
    }
    
    var maxRPM: Double {
        switch engine {
        case .v8: return 7000.0
        case .v10: return 8200.0
        case .v12: return 9500.0
        }
    }
    
    var engineInertiaUp: Double {
        switch engine {
        case .v8: return 0.11
        case .v10: return 0.16
        case .v12: return 0.22
        }
    }
    
    var engineInertiaDown: Double {
        switch engine {
        case .v8: return 0.06
        case .v10: return 0.09
        case .v12: return 0.14
        }
    }
    
    var creepAssistStrength: Double {
        switch engine {
        case .v8: return 0.32
        case .v10: return 0.24
        case .v12: return 0.17
        }
    }
    
    var stallDelayFrames: Int {
        switch engine {
        case .v8: return 18
        case .v10: return 12
        case .v12: return 7
        }
    }
    
    struct Input {
        let rpm: Double
        let speed: Double
        let gear: Gear
        let clutchLevel: Double
        let gasLevel: Double
        let brakeLevel: Double
        let boostLevel: Double
    }
    
    struct Output {
        let rpm: Double
        let speed: Double
        let boostLevel: Double
        let isLugging: Bool
        let wheelRPM: Double
    }
    
    func step(input: Input) -> Output {
        // Apply braking deceleration
        var nextSpeed = input.speed
        if input.brakeLevel > 0.0 {
            let brakingForce = input.brakeLevel * 0.75
            if nextSpeed > 0 {
                nextSpeed = max(0.0, nextSpeed - brakingForce)
            } else if nextSpeed < 0 {
                nextSpeed = min(0.0, nextSpeed + brakingForce)
            }
        }
        
        // Calculate clutch slip coefficient:
        // 1.0 = fully disengaged (slip), 0.0 = fully engaged (locked)
        let clutchSlip: Double
        if input.clutchLevel >= 0.70 {
            clutchSlip = 1.0
        } else if input.clutchLevel <= 0.20 {
            clutchSlip = 0.0
        } else {
            clutchSlip = (input.clutchLevel - 0.20) / 0.50
        }
        
        // Calculate engine lugging
        let isLugging = input.gear != .neutral && input.clutchLevel < 0.3 && input.rpm < 1100.0 && input.gasLevel > 0.25
        
        // 4. Calculate Engine RPM and Vehicle Speed (Continuous Blending Logic)
        let factor = input.gear.speedFactor
        let wheelRPM = factor != 0 ? (abs(nextSpeed) / abs(factor)) * 1000.0 : 0.0
        
        // Calculate Auto-Throttle (ECU Idle Governor)
        var effectiveGas = input.gasLevel
        if input.gear != .neutral && input.clutchLevel < 0.70 {
            let loadFactor = 1.0 - clutchSlip
            
            // 1. Proactive Creep Assist: raises RPM slightly as clutch enters bite zone
            let proactiveAssist = creepAssistStrength * loadFactor
            
            // 2. Reactive Anti-Stall Assist: kicks in harder if RPM gets dragged down below idle
            var reactiveAssist: Double = 0.0
            if input.rpm < idleRPM {
                reactiveAssist = min(0.35, (idleRPM - input.rpm) / 250.0 * loadFactor)
            }
            
            effectiveGas = max(effectiveGas, max(proactiveAssist, reactiveAssist))
        }
        
        let engineFreeRPM = idleRPM + (effectiveGas * (redlineRPM - idleRPM))
        
        let isNeutral = input.gear == .neutral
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
        
        var nextRPM = input.rpm + (finalTargetRPM - input.rpm) * finalRevSpeed
        
        // Limit RPM bounce near redline
        if nextRPM > redlineRPM {
            nextRPM += Double.random(in: -150...50)
            nextRPM = min(nextRPM, maxRPM)
        }
        
        // Turbo Boost Logic
        let rpmFactor = max(0.0, (nextRPM - 2000.0) / 4500.0)
        let loadMultiplier = isNeutral ? 0.15 : 1.0
        let targetBoost = input.gasLevel * rpmFactor * 1.5 * loadMultiplier
        let nextBoost = input.boostLevel + (targetBoost - input.boostLevel) * 0.08
        
        // Torque transfer speed calculation
        let coastDecel = 0.1 * transitionWeight
        let slipFactor = 1.0 - clutchSlip
        let speedDifference = engineFreeRPM - wheelRPM
        let torque = slipFactor * (speedDifference / 1000.0)
        
        let gearRatioRawValue = Double(input.gear.rawValue)
        let gearTorqueFactor = gearRatioRawValue > 0 ? 1.0 / gearRatioRawValue : 1.0
        let acceleration = torque * 0.15 * gearTorqueFactor
        
        if input.gear == .reverse {
            nextSpeed -= acceleration
            nextSpeed = max(-30, min(0, nextSpeed))
        } else if input.gear != .neutral {
            nextSpeed += acceleration
            nextSpeed = max(0, min(350, nextSpeed))
        }
        
        if nextSpeed > 0 {
            nextSpeed = max(0.0, nextSpeed - coastDecel)
        } else if nextSpeed < 0 {
            nextSpeed = min(0.0, nextSpeed + coastDecel)
        }
        
        return Output(
            rpm: nextRPM,
            speed: nextSpeed,
            boostLevel: nextBoost,
            isLugging: isLugging,
            wheelRPM: wheelRPM
        )
    }
}
