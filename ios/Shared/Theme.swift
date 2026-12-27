import LinienCore
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255)
    }

    static let ground = Color(hex: 0x02040a)
    // Only the old contour view still uses these two
    static let contour = Color(hex: 0x22342e)
    static let mainContour = Color(hex: 0x5f8577)
}

func daypartColor(_ part: Daypart) -> Color {
    switch part {
    case .tag: return Color(hex: 0x6ff0c4)
    case .abend: return Color(hex: 0xff9a75)
    case .nacht: return Color(hex: 0x7fc4ff)
    }
}

let german = Locale(identifier: "de_DE")

func clockText(_ date: Date) -> String {
    date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(german))
}

func dayText(_ date: Date) -> String {
    date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(german))
}
