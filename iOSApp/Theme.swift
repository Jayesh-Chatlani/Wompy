// Theme.swift — soft pastel palette for Wompy's UI.
//
// Kid-safe defaults: large touch targets, high contrast text-on-background,
// nothing flashing/animated that competes with Wompy's voice.

import SwiftUI

enum WompyTheme {
    static let background = Color(red: 0.99, green: 0.97, blue: 0.94)
    static let card = Color.white
    static let primaryText = Color(red: 0.15, green: 0.15, blue: 0.20)
    static let secondaryText = Color(red: 0.45, green: 0.45, blue: 0.50)
    static let accent = Color(red: 0.97, green: 0.78, blue: 0.36)        // soft amber
    static let accentSoft = Color(red: 0.97, green: 0.78, blue: 0.36).opacity(0.18)

    // Speaker bubble colors — Wompy is warm, child is cool, distinct
    static let wompyBubble = Color(red: 1.00, green: 0.93, blue: 0.78)
    static let childBubble = Color(red: 0.86, green: 0.92, blue: 0.99)

    static let largeTapTarget: CGFloat = 56
    static let cornerRadius: CGFloat = 20
}
