//
//  EngineType.swift
//  Shifter
//

import SwiftUI

enum EngineType: String, CaseIterable, Identifiable {
    case v8 = "V8"
    case v10 = "V10"
    case v12 = "V12"
    
    var id: String { self.rawValue }
    
    var fullName: String {
        switch self {
        case .v8: return "V8 Muscle"
        case .v10: return "V10 F1"
        case .v12: return "V12 Exotic"
        }
    }
}
