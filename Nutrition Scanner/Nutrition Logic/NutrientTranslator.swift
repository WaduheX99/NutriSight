//
//  NutrientTranslator.swift
//  Nutrition Scanner
//
//  Created by Faza Faresha Affandi on 31/01/26.
//

import Foundation

struct NutrientTranslator {
    
    /// Maps Indonesian/mixed nutrient keywords to standardized English display names
    private static let translationMap: [String: String] = [
        // Sugar
        "gula": "Sugar",
        "sugar": "Sugar",
        "sugars": "Sugar",
        "total sugar": "Sugar",
        
        // Salt/Sodium
        "garam": "Salt",
        "salt": "Salt",
        "sodium": "Sodium",
        "natrium": "Sodium",
        "garam (natrium)": "Sodium",
        "a (natrium)": "Sodium",
        
        // Fat
        "lemak": "Fat",
        "emak": "Fat",
        "lamak": "Fat",
        "fat": "Fat",
        "lemak total": "Total Fat",
        "emak total": "Total Fat",
        "total fat": "Total Fat",
        "lipid": "Fat",
        
        // Saturated Fat
        "lemak jenuh": "Saturated Fat",
        "lamak jenuh": "Saturated Fat",
        "jenuh": "Saturated Fat",
        "saturated": "Saturated Fat",
        "saturated fat": "Saturated Fat",
        
        // Trans Fat
        "lemak trans": "Trans Fat",
        "trans": "Trans Fat",
        "trans fat": "Trans Fat",
        
        // Protein
        "protein": "Protein",
        "proteina": "Protein",
        "notein": "Protein",
        "tein": "Protein",
        
        // Carbohydrate
        "karbohidrat": "Carbohydrate",
        "karbo": "Carbohydrate",
        "carb": "Carbohydrate",
        "carbohydrate": "Carbohydrate",
        "karbohidrat total": "Total Carbohydrate",
        "total carb": "Total Carbohydrate",
        "total carbohydrate": "Total Carbohydrate",
        
        // Fiber
        "serat": "Fiber",
        "fiber": "Fiber",
        "fibre": "Fiber",
        "serat pangan": "Dietary Fiber",
        "you pangen": "Dietary Fiber",
        "pangan": "Dietary Fiber",
        "dietary fiber": "Dietary Fiber",
        
        // Energy/Calories
        "energi": "Energy",
        "energy": "Energy",
        "kalori": "Calories",
        "calories": "Calories",
        "energi total": "Total Energy",
        "total energy": "Total Energy",
        "energi dari lemak": "Energy from Fat",
        "energy from fat": "Energy from Fat",
        
        // Cholesterol
        "kolesterol": "Cholesterol",
        "cholesterol": "Cholesterol",
        
        // Vitamins & Minerals
        "vitamin": "Vitamin",
        "mineral": "Mineral",
        "kalsium": "Calcium",
        "calcium": "Calcium",
        "zat besi": "Iron",
        "iron": "Iron"
    ]
    
    /// Translate nutrient name to English display name
    /// - Parameter text: Original text (e.g., "gula 10g", "Lemak Total / Total Fat 2g")
    /// - Returns: English display name (e.g., "Sugar", "Total Fat")
    static func translateToEnglish(_ text: String) -> String {
        let lowerText = text.lowercased()
        
        // Try exact match first (prioritize longer matches)
        let sortedKeys = translationMap.keys.sorted { $0.count > $1.count }
        
        for keyword in sortedKeys {
            if lowerText.contains(keyword) {
                return translationMap[keyword] ?? capitalizeFirst(keyword)
            }
        }
        
        // If no match found, extract first word and capitalize
        let firstWord = text.split(separator: " ").first.map(String.init) ?? text
        return capitalizeFirst(firstWord)
    }
    
    /// Helper: Capitalize first letter of a string
    private static func capitalizeFirst(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        return text.prefix(1).uppercased() + text.dropFirst()
    }
    
    /// Extract just the nutrient keyword from a full line
    /// Example: "Lemak Total / Total Fat 2g" -> "lemak total"
    static func extractKeyword(from text: String) -> String {
        let lowerText = text.lowercased()
        
        // Remove numbers and units
        var cleaned = lowerText
        cleaned = cleaned.replacingOccurrences(of: #"\d+[.,]?\d*\s*(g|gr|gram|mg|mgs|mcg|kcal|kkal|cal|kj|%|ml|l)"#, with: "", options: .regularExpression)
        
        // Remove common separators and extra text
        cleaned = cleaned.replacingOccurrences(of: "/", with: " ")
        cleaned = cleaned.replacingOccurrences(of: "(", with: " ")
        cleaned = cleaned.replacingOccurrences(of: ")", with: " ")
        
        let parts = cleaned.components(separatedBy: " ").filter { !$0.isEmpty }
        
        let indonesianKeywords = ["gula", "garam", "natrium", "lemak", "emak", "lamak", "jenuh", "trans", 
                                 "protein", "notein", "karbohidrat", "karbo", "serat", "pangan", 
                                 "energi", "kalori", "kolesterol"]
        
        for part in parts {
            if indonesianKeywords.contains(part) {
                if let index = parts.firstIndex(of: part), index + 1 < parts.count {
                    let combined = "\(part) \(parts[index + 1])"
                    if translationMap.keys.contains(combined) {
                        return combined
                    }
                }
                return part
            }
        }
        
        return parts.prefix(2).joined(separator: " ").trimmingCharacters(in: .whitespaces)
    }
}
