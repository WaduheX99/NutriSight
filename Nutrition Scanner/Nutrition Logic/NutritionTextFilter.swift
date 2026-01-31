import Foundation

struct NutritionTextFilter {
    
    // MARK: - Configuration
    
    // Blocklist: Coding symbols and invalid characters
    private static let blockListSymbols = [
        "{", "}", ";", "var ", "let ", "func ", "class ", "import ", "//", 
        "print(", "return", "void", "static", "const", "=>", "<!--", "-->",
        "<?", "?>", "[", "]", "await", "async"
    ]
    
    // Blacklist: Non-nutrient words (minimal - only pure headers)
    private static let nonNutrientWords = [
        "ingredien", "komposisi", "bahan", "ingredients", "composition",
        "produced", "diproduksi", "manufactured", "dibuat", 
        "halal", "mui", "bpom", "exp", "expired", "best before",
        "net weight", "berat bersih", "netto",
        "barcode", "kode", "batch", "lot",
        "serving size", "takaran saji", "per container",
        "produk", "product", "brand", "merek",
        "pt ", "cv ", "ud ", "pabrik", "factory"
    ]
    
    // Valid units for nutrition values
    private static let validUnits = "(g|gr|gram|mg|mgs|mcg|kcal|kkal|cal|kj|%|ml|l)"
    
    // Nutrient keywords (including OCR error variations)
    private static let nutrientKeywords = [
        "sugar", "gula", "sugars", "total sugar",
        "salt", "garam", "sodium", "natrium",
        "fat", "lemak", "emak", "lipid", "jenuh", "lamak", "saturated", "trans", "lemak total", "total fat", "emak total",
        "calories", "kalori", "energy", "energi", "total energy", "energi total", "energi dari lemak", "energy from fat",
        "protein", "proteina", "notein", "tein",
        "fiber", "fibre", "serat", "dietary fiber", "serat pangan", "pangan", "you pangen",
        "carb", "karbo", "karbohidrat", "carbohydrate", "total carb", "karbohidrat total",
        "cholesterol", "kolesterol",
        "vitamin", "mineral", "kalsium", "calcium", "zat besi", "iron"
    ].joined(separator: "|")
    
    // MARK: - Public Methods
    
    // Filter OCR text to valid nutrition lines with preprocessing
    static func filterNutritionLines(from ocrText: String) -> [String] {
        var allLines: [String] = []
        
        // Check format: comma-separated or list
        if ocrText.contains(",") && ocrText.components(separatedBy: ",").count > 2 {
            allLines = ocrText.components(separatedBy: ",")
        } else {
            allLines = ocrText.components(separatedBy: .newlines)
        }
        
        // Preprocess: Normalize and close gaps
        let processedLines = allLines.map { preprocessLine($0) }
        
        // Try horizontal layout first (keyword + value on same line)
        var validLines = processedLines
            .filter { !$0.isEmpty }
            .filter { isValidNutritionLine($0) }
        
        // Try vertical layout if no matches (names and values on separate lines)
        if validLines.isEmpty {
            print("⚠️ No horizontal matches found. Trying vertical layout...")
            validLines = tryVerticalLayout(lines: processedLines)
        }
        
        return validLines
    }
    
    // Handle vertical layout where names and values are on separate lines
    private static func tryVerticalLayout(lines: [String]) -> [String] {
        var results: [String] = []
        var nutrientNames: [(index: Int, name: String)] = []
        var values: [(index: Int, value: String, unit: String)] = []
        
        // Categorize lines by type
        for (index, line) in lines.enumerated() {
            let lowerLine = line.lowercased()
            
            if containsNutrientKeyword(lowerLine) && !hasNumberWithUnit(lowerLine) {
                nutrientNames.append((index, line))
                print("  📝 Found nutrient name at line \(index): '\(line)'")
            }
            else if hasNumberWithUnit(lowerLine) {
                if let (value, unit) = extractNumberAndUnit(from: lowerLine) {
                    values.append((index, value, unit))
                    print("  🔢 Found value at line \(index): '\(value) \(unit)'")
                }
            }
        }
        
        // Match names with closest values
        for nutrient in nutrientNames {
            if let matchedValue = values.first(where: { $0.index > nutrient.index && $0.index <= nutrient.index + 5 }) {
                let combined = "\(nutrient.name) \(matchedValue.value) \(matchedValue.unit)"
                results.append(combined)
                print("  ✅ MATCHED: '\(combined)'")
            }
        }
        
        return results
    }
    
    // Check if line has number + unit
    private static func hasNumberWithUnit(_ text: String) -> Bool {
        let pattern = #"(\d+[.,]?\d*)\s*(\#(validUnits))"#
        if let regex = try? NSRegularExpression(pattern: pattern) {
            let range = NSRange(location: 0, length: text.utf16.count)
            return regex.firstMatch(in: text, options: [], range: range) != nil
        }
        return false
    }
    
    // Extract number and unit from line
    private static func extractNumberAndUnit(from text: String) -> (String, String)? {
        let pattern = #"(\d+[.,]?\d*)\s*(\#(validUnits))"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: text, options: [], range: NSRange(location: 0, length: text.utf16.count)) {
            
            if let numberRange = Range(match.range(at: 1), in: text),
               let unitRange = Range(match.range(at: 2), in: text) {
                let number = String(text[numberRange])
                let unit = String(text[unitRange])
                return (number, unit)
            }
        }
        return nil
    }
    
    // Preprocessing: Closes large gaps and normalizes text
    // Example: "Gula                    10g" -> "Gula 10g"
    private static func preprocessLine(_ line: String) -> String {
        var processed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove multiple consecutive spaces/tabs
        while processed.contains("  ") {
            processed = processed.replacingOccurrences(of: "  ", with: " ")
        }
        
        // Replace tabs with single space
        processed = processed.replacingOccurrences(of: "\t", with: " ")
        
        // Clean up table formatting characters
        processed = processed.replacingOccurrences(of: "|", with: " ")
        
        // Remove standalone percentage at end (like "13%")
        let percentPattern = "\\s+\\d+%\\s*$"
        if let regex = try? NSRegularExpression(pattern: percentPattern) {
            let range = NSRange(location: 0, length: processed.utf16.count)
            processed = regex.stringByReplacingMatches(
                in: processed,
                range: range,
                withTemplate: ""
            )
        }
        
        // Remove asterisk at end (footnotes)
        processed = processed.replacingOccurrences(of: " *", with: "")
        
        // Final trim
        processed = processed.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return processed
    }
    
    // Main validation: Check if text is valid nutrition line
    static func isValidNutritionLine(_ text: String) -> Bool {
        let cleanLine = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lowerLine = cleanLine.lowercased()
        
        // Check empty
        if cleanLine.isEmpty { return false }
        
        // Check minimum length (5 chars)
        if cleanLine.count < 5 { return false }
        
        // Check for coding symbols
        if containsBlocklistedSymbols(lowerLine) { return false }
        
        // Check for nutrient keyword (most important)
        if !containsNutrientKeyword(lowerLine) { return false }
        
        // Check format: [Nutrient] + [Number] + [Unit]
        let isValid = isStrictNutritionFormat(text: lowerLine)
        if isValid {
            print("    ✅ ACCEPTED: '\(cleanLine)'")
        }
        return isValid
    }
    
    // MARK: - Private Helpers
    
    private static func containsBlocklistedSymbols(_ text: String) -> Bool {
        return blockListSymbols.contains(where: { text.contains($0) })
    }
    
    private static func containsNonNutrientWords(_ text: String) -> Bool {
        return nonNutrientWords.contains(where: { text.contains($0) })
    }
    
    private static func containsNutrientKeyword(_ text: String) -> Bool {
        let pattern = "(?i)\\b(\(nutrientKeywords))\\b"
        
        do {
            let regex = try NSRegularExpression(pattern: pattern)
            let range = NSRange(location: 0, length: text.utf16.count)
            return regex.firstMatch(in: text, options: [], range: range) != nil
        } catch {
            return false
        }
    }
    
    private static func isStrictNutritionFormat(text: String) -> Bool {
        if text.count > 200 { return false }
        
        // Pattern: [Keyword] [optional bilingual/parentheses] [Number] [Unit]
        // Handles: "Gula 10g" and "Lemak Total / Total Fat 2 g"
        let pattern = #"(?i)(\#(nutrientKeywords))[\s/()a-z]*?(\d+[.,]?\d*)\s*(\#(validUnits))"#
        
        do {
            let regex = try NSRegularExpression(pattern: pattern)
            let range = NSRange(location: 0, length: text.utf16.count)
            
            if let match = regex.firstMatch(in: text, options: [], range: range) {
                // Validate number is reasonable (max 10000)
                if let numberRange = Range(match.range(at: 3), in: text) {
                    let numberString = String(text[numberRange]).replacingOccurrences(of: ",", with: ".")
                    if let number = Double(numberString) {
                        return number <= 10000
                    }
                }
                return true
            }
            return false
        } catch {
            print("Regex Error: \(error.localizedDescription)")
            return false
        }
    }
    
    // MARK: - Legacy Support
    
    @available(*, deprecated, message: "Use filterNutritionLines instead")
    static func isValidLine(_ text: String) -> Bool {
        let processed = preprocessLine(text)
        return isValidNutritionLine(processed)
    }
}
