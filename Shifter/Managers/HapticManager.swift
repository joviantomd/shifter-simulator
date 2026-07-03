//
//  HapticManager.swift
//  Shifter
//

import UIKit

class HapticManager {
    static let shared = HapticManager()
    
    private init() {}
    
    /// Triggered when a gear is successfully engaged
    func gearSelected() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
    }
    
    /// Triggered when the shifter enters the neutral center area
    func shiftNeutral() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }
    
    /// Triggered when shifter is forced without clutch (grinding)
    func gearGrind() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.error)
    }
    
    /// Triggered when the engine stalls (dies)
    func engineStall() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.warning)
    }
    
    /// Triggered when achieving a challenge milestone or perfect shift
    func successFeedback() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }
    
    /// Triggered periodically when engine is lugging (straining)
    func engineLuggingPulse() {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.prepare()
        generator.impactOccurred(intensity: 0.6)
    }
    
    /// Triggered periodically to simulate engine running vibration
    func engineRumbleTick(intensity: CGFloat) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: intensity)
    }
    
    /// Triggered when the shifter stick hits the gates
    func gateClick() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: 0.45)
    }
}
