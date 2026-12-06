import SwiftUI

enum Theme {
    static let bgTop = Color(red: 0.08, green: 0.07, blue: 0.19)
    static let bgBottom = Color(red: 0.17, green: 0.10, blue: 0.33)
    static let card = Color(red: 0.21, green: 0.18, blue: 0.40)
    static let accent = Color(red: 1.0, green: 0.78, blue: 0.30)

    static var background: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
    }

    static func gradeColor(_ grade: Grade) -> Color {
        switch grade {
        case .again: return Color(red: 0.90, green: 0.30, blue: 0.35)
        case .hard: return Color(red: 0.95, green: 0.55, blue: 0.20)
        case .good: return Color(red: 0.25, green: 0.72, blue: 0.45)
        case .easy: return Color(red: 0.30, green: 0.55, blue: 0.95)
        }
    }
}
