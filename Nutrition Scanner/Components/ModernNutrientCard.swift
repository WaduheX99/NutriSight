//
//  ModernNutrientCard.swift
//  Nutrition Scanner
//
//  Created by Faza Faresha Affandi on 30/01/26.
//

import SwiftUI

struct ModernNutrientCard: View {
    let item: NutrientItem
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    item.status.color.opacity(0.8),
                                    item.status.color.opacity(0.6)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 40, height: 40)
                        .shadow(color: item.status.color.opacity(0.4), radius: 6, x: 0, y: 3)
                    
                    Image(systemName: item.status.icon)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                }
                
                // Status Badge
                Text(item.status.rawValue.uppercased())
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(item.status.color)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(item.status.color.opacity(0.15))
                    )
                    .overlay(
                        Capsule()
                            .stroke(item.status.color.opacity(0.3), lineWidth: 0.5)
                    )
                    .fixedSize()
            }
            .frame(width: 60)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(item.displayName)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(Color(hex: "111827"))
                    .fixedSize(horizontal: false, vertical: true)
                
                Text(item.rawText)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(Color(hex: "4B5563"))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }
}
