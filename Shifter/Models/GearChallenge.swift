//
//  GearChallenge.swift
//  Shifter
//

import Foundation

enum ChallengeType {
    case upshift
    case downshift
    case speedMatch
}

struct GearChallenge {
    let type: ChallengeType
    let startGear: Gear
    let targetGear: Gear
    let targetSpeedRange: ClosedRange<Double>
    let instruction: String
    let hint: String
}
