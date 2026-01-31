//
//  NutrientModel.swift
//  Nutrition Scanner
//
//  Created by Faza Faresha Affandi on 27/01/26.
//

import SwiftUI

enum HealthStatus: String {
    case excellent = "Low"
    case moderate = "Medium"
    case hazard = "High"
    case unknown = "Unknown"
    
    var color: Color {
        switch self {
        case .excellent, .unknown: return .green
        case .moderate: return .yellow
        case .hazard: return .red
        }
    }
    
    var icon: String {
        switch self {
        case .excellent: return "checkmark.shield.fill"
        case .moderate: return "exclamationmark.triangle.fill"
        case .hazard: return "xmark.octagon.fill"
        case .unknown: return "questionmark.circle"
        }
    }
}

struct NutrientItem: Identifiable {
    let id = UUID()
    let category: String
    let displayName: String
    let rawText: String   
    let status: HealthStatus
}
