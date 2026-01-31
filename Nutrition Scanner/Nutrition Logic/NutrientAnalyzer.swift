//
//  NutrientAnalyzer.swift
//  Nutrition Scanner
//
//  Created by Faza Faresha Affandi on 27/01/26.
//

import Foundation
import NaturalLanguage
import CoreML
import Combine

class NutrientAnalyzer: ObservableObject {
    @Published private var nutrientsDict: [String: NutrientItem] = [:]
    @Published var displayItems: [NutrientItem] = []
    @Published var overallVerdict: String = "Scan Product"
    @Published var overallColor: String = "gray"
    
    private var model: NLModel?
    
    init() {
        loadModel()
    }
    
    private func loadModel() {
        do {
            let config = MLModelConfiguration()
            if let modelURL = Bundle.main.url(forResource: "CompositionLabel2", withExtension: "mlmodelc") {
                let mlModel = try MLModel(contentsOf: modelURL, configuration: config)
                self.model = try NLModel(mlModel: mlModel)
            } else {
                print("❌ Model not found")
            }
        } catch {
            print("❌ Error loading model: \(error)")
        }
    }
    
    func analyzeText(text: String) {
        guard let model = model else { return }
        
        // 1. STRICT FILTERING: Use the enhanced NutritionTextFilter
        let validLines = NutritionTextFilter.filterNutritionLines(from: text)
        
        // 2. Process only valid nutrition lines
        for line in validLines {
            let cleanLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if let label = model.predictedLabel(for: cleanLine) {
                let parsedItem = parsePrediction(label: label, rawText: cleanLine)
                
                DispatchQueue.main.async {
                    if parsedItem.status != .unknown {
                        self.nutrientsDict[parsedItem.category] = parsedItem
                        self.updateDisplayData()
                    }
                }
            }
        }
    }
    
    private func updateDisplayData() {
        // Nutrition Order
        let order = ["Sugar", "Salt", "Fat", "SaturatedFat", "TransFat", "Calories", "Carbs", "Protein", "Fiber", "Cholesterol"]
        
        self.displayItems = nutrientsDict.values.sorted { item1, item2 in
            let index1 = order.firstIndex(of: item1.category) ?? 99
            let index2 = order.firstIndex(of: item2.category) ?? 99
            return index1 < index2
        }
        
        calculateVerdict()
    }
    
    private func parsePrediction(label: String, rawText: String) -> NutrientItem {
        // Format label: "Sugar_Hazard"
        let components = label.components(separatedBy: "_")
        let categoryKey = components.first ?? "Other"
        let statusString = components.last ?? "Unknown"
        
        let displayName = NutrientTranslator.translateToEnglish(rawText)
        
        var status: HealthStatus = .unknown
        switch statusString {
        case "Excellent", "Low": status = .excellent
        case "Moderate": status = .moderate
        case "Hazard", "High": status = .hazard
        default: status = .unknown
        }
        
        return NutrientItem(category: categoryKey, displayName: displayName, rawText: rawText, status: status)
    }
    
    private func calculateVerdict() {
        if displayItems.isEmpty {
            overallVerdict = "Scan Product"
            overallColor = "gray"
            return
        }
        
        if displayItems.contains(where: { $0.status == .hazard }) {
            overallVerdict = "LIMIT CONSUMPTION"
            overallColor = "red"
        } else if displayItems.contains(where: { $0.status == .moderate }) {
            overallVerdict = "CONSUME WITH CARE"
            overallColor = "yellow"
        } else {
            overallVerdict = "SAFE TO CONSUME"
            overallColor = "green"
        }
    }
    
    func reset() {
        nutrientsDict.removeAll()
        displayItems.removeAll()
        overallVerdict = "Scan Product"
        overallColor = "gray"
    }
}
