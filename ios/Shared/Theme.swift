import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255)
    }

    static let ground = Color(hex: 0x070b0a)
    static let contour = Color(hex: 0x22342e)
    static let mainContour = Color(hex: 0x5f8577)
    static let dateText = Color(hex: 0x8fa39b)
    static let text = Color(hex: 0xd9dbde)
    static let border = Color(hex: 0x2b3b36)
}

let german = Locale(identifier: "de_DE")

func clockText(_ date: Date) -> String {
    date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(german))
}

func dayText(_ date: Date) -> String {
    date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(german))
}
