//
//  Gear.swift
//  Shifter
//

import SwiftUI

enum Gear: Int, CaseIterable, CustomStringConvertible {
    case neutral = 0
    case first = 1
    case second = 2
    case third = 3
    case fourth = 4
    case fifth = 5
    case sixth = 6
    case reverse = 7
    
    var description: String {
        switch self {
        case .neutral: return "N"
        case .first: return "1"
        case .second: return "2"
        case .third: return "3"
        case .fourth: return "4"
        case .fifth: return "5"
        case .sixth: return "6"
        case .reverse: return "R"
        }
    }
    
    var speedFactor: Double {
        switch self {
        case .neutral: return 0.0
        case .first: return 9.0
        case .second: return 16.0
        case .third: return 25.0
        case .fourth: return 35.0
        case .fifth: return 46.0
        case .sixth: return 56.0
        case .reverse: return -9.0
        }
    }
}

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
