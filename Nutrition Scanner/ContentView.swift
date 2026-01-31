//
//  ContentView.swift
//  Nutrition Scanner
//
//  Created by Faza Faresha Affandi on 24/01/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var analyzer = NutrientAnalyzer()
    @State private var showInstructions = true
    @State private var isExpanded = false
    @State private var dragOffset: CGFloat = 0
    
    var body: some View {
        ZStack {
            // Camera with tap-to-focus
            CustomTextScannerView { text in
                analyzer.analyzeText(text: text)
                withAnimation { showInstructions = false }
            }
            .edgesIgnoringSafeArea(.all)
            
            // Floating instructions (auto-hide after 2s)
            if showInstructions && analyzer.displayItems.isEmpty {
                VStack {
                    Spacer()
                    
                    VStack(spacing: 16) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                        
                        Text("Tap to Focus")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.5), radius: 5, x: 0, y: 2)
                        
                        HStack(spacing: 20) {
                            Label("Tap", systemImage: "hand.tap")
                            Label("Pinch", systemImage: "arrow.up.left.and.arrow.down.right")
                        }
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.3))
                        .cornerRadius(20)
                    }
                    .transition(.scale.combined(with: .opacity))
                    
                    Spacer().frame(height: 320)
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation(.easeOut(duration: 0.5)) {
                            showInstructions = false
                        }
                    }
                }
            }
            
            // Draggable modal sheet
            GeometryReader { geometry in
                VStack {
                    Spacer()
                    
                    VStack(spacing: 0) {
                        // Header with gradient (always visible)
                        ZStack {
                            LinearGradient(
                                gradient: Gradient(colors: getGradientColors(analyzer.overallColor)),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            
                            VStack(spacing: 0) {
                                // Drag handle
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.white.opacity(0.5))
                                    .frame(width: 40, height: 5)
                                    .padding(.top, 8)
                                    .padding(.bottom, 12)
                                
                                HStack(alignment: .center, spacing: 15) {
                                    // Verdict icon
                                    ZStack {
                                        Circle()
                                            .fill(Color.white.opacity(0.3))
                                            .frame(width: 60, height: 60)
                                        
                                        Image(systemName: getVerdictIcon(analyzer.overallColor))
                                            .font(.system(size: 30, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Summary")
                                            .font(.caption)
                                            .fontWeight(.medium)
                                            .foregroundColor(.white.opacity(0.9))
                                            .textCase(.uppercase)
                                            .tracking(1)
                                        
                                        Text(analyzer.overallVerdict)
                                            .font(.system(size: 18, weight: .bold, design: .rounded))
                                            .foregroundColor(.white)
                                    }
                                    
                                    Spacer()
                                    
                                    // Reset button
                                    Button(action: {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                            analyzer.reset()
                                            showInstructions = true
                                        }
                                    }) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.white.opacity(0.3))
                                                .frame(width: 44, height: 44)
                                            
                                            Image(systemName: "arrow.clockwise")
                                                .font(.system(size: 18, weight: .semibold))
                                                .foregroundColor(.white)
                                        }
                                    }
                                }
                                .padding(.horizontal, 20)
                                .padding(.bottom, 20)
                            }
                        }
                        .frame(height: 120)
                        
                        // Content area (slides up when expanded)
                        ZStack {
                            Color.white.opacity(0.95)
                            
                            ScrollView(showsIndicators: false) {
                                VStack(spacing: 14) {
                                    if analyzer.displayItems.isEmpty {
                                        // Empty state
                                        VStack(spacing: 16) {
                                            Image(systemName: "camera.viewfinder")
                                                .font(.system(size: 60))
                                                .foregroundColor(Color(hex: "6B7280"))
                                                .padding(.top, 30)
                                            
                                            Text("Point at Nutrition Label")
                                                .font(.title3)
                                                .fontWeight(.semibold)
                                                .foregroundColor(Color(hex: "1F2937"))
                                            
                                            Text("Scan will start automatically")
                                                .font(.subheadline)
                                                .foregroundColor(Color(hex: "4B5563"))
                                                .padding(.bottom, 30)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 40)
                                    } else {
                                        // Nutrition cards (up to 10 items)
                                        LazyVStack(spacing: 12) {
                                            ForEach(Array(analyzer.displayItems.prefix(10).enumerated()), id: \.element.id) { index, item in
                                                ModernNutrientCard(item: item)
                                                    .transition(.asymmetric(
                                                        insertion: .scale.combined(with: .opacity),
                                                        removal: .opacity
                                                    ))
                                                    .animation(.spring(response: 0.4, dampingFraction: 0.7).delay(Double(index) * 0.05), value: analyzer.displayItems.count)
                                            }
                                        }
                                        .padding(.top, 16)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.bottom, 20)
                            }
                            .frame(height: isExpanded ? geometry.size.height * 0.6 : 0)
                        }
                        .frame(height: isExpanded ? geometry.size.height * 0.6 : 0)
                        .clipped()
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color.clear)
                    .cornerRadius(30, corners: [.topLeft, .topRight])
                    .offset(y: dragOffset)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let translation = value.translation.height
                                if isExpanded {
                                    dragOffset = max(0, translation)
                                } else {
                                    dragOffset = min(0, translation)
                                }
                            }
                            .onEnded { value in
                                let translation = value.translation.height
                                let velocity = value.predictedEndTranslation.height - translation
                                
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    if isExpanded {
                                        if translation > 100 || velocity > 500 {
                                            isExpanded = false
                                        }
                                    } else {
                                        if translation < -100 || velocity < -500 {
                                            isExpanded = true
                                        }
                                    }
                                    dragOffset = 0
                                }
                            }
                    )
                }
                .edgesIgnoringSafeArea(.bottom)
            }
        }
    }
    
    // Gradient colors for verdict status
    func getGradientColors(_ colorName: String) -> [Color] {
        switch colorName {
        case "green":
            return [Color(hex: "34D399"), Color(hex: "10B981")]
        case "yellow":
            return [Color(hex: "FBBF24"), Color(hex: "F59E0B")]
        case "red":
            return [Color(hex: "F87171"), Color(hex: "EF4444")]
        default:
            return [Color(hex: "9CA3AF"), Color(hex: "6B7280")]
        }
    }
    
    // Icon for verdict status
    func getVerdictIcon(_ colorName: String) -> String {
        switch colorName {
        case "green": return "checkmark.shield.fill"
        case "yellow": return "exclamationmark.triangle.fill"
        case "red": return "xmark.octagon.fill"
        default: return "questionmark.circle.fill"
        }
    }
}
