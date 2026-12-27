import Foundation

public struct Segment {
    public let x1, y1, x2, y2: Double
    public let isMain: Bool
}

/// Contour lines of a slowly drifting wave field (marching squares).
public func contourSegments(width: Double, height: Double, phase: Double, cell: Double) -> [Segment] {
    guard width > 0, height > 0, cell > 0 else { return [] }
    let columns = Int((width / cell).rounded(.up)) + 1
    let rows = Int((height / cell).rounded(.up)) + 1
    var field = [Double](repeating: 0, count: columns * rows)
    for row in 0..<rows {
        for column in 0..<columns {
            let x = Double(column) * cell / width * 3
            let y = Double(row) * cell / width * 3
            var value = sin(x * 1.3 + phase) + sin(y * 1.1 - phase * 0.7)
            value += sin((x + y) * 0.9 + phase * 0.5) + sin(hypot(x - 2.2, y - 3.4) * 2.2 - phase)
            field[row * columns + column] = value
        }
    }

    var segments: [Segment] = []
    for level in stride(from: -3.0, through: 3.0, by: 0.5) {
        for row in 0..<(rows - 1) {
            for column in 0..<(columns - 1) {
                let a = field[row * columns + column] - level
                let b = field[row * columns + column + 1] - level
                let c = field[(row + 1) * columns + column] - level
                let d = field[(row + 1) * columns + column + 1] - level
                let i = Double(column), j = Double(row)
                var cuts: [(Double, Double)] = []
                if a * b < 0 { cuts.append((i + a / (a - b), j)) }
                if b * d < 0 { cuts.append((i + 1, j + b / (b - d))) }
                if c * d < 0 { cuts.append((i + c / (c - d), j + 1)) }
                if a * c < 0 { cuts.append((i, j + a / (a - c))) }
                var k = 0
                while k + 1 < cuts.count {
                    segments.append(Segment(x1: cuts[k].0 * cell, y1: cuts[k].1 * cell,
                                            x2: cuts[k + 1].0 * cell, y2: cuts[k + 1].1 * cell,
                                            isMain: level == 0))
                    k += 2
                }
            }
        }
    }
    return segments
}
