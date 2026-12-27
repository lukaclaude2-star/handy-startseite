import LinienCore
import SwiftUI

struct LinesView: View {
    let phase: Double

    var body: some View {
        Canvas { context, size in
            var thin = Path()
            var main = Path()
            for s in contourSegments(width: size.width, height: size.height, phase: phase, cell: 9) {
                let from = CGPoint(x: s.x1, y: s.y1), to = CGPoint(x: s.x2, y: s.y2)
                if s.isMain {
                    main.move(to: from)
                    main.addLine(to: to)
                } else {
                    thin.move(to: from)
                    thin.addLine(to: to)
                }
            }
            context.stroke(thin, with: .color(.contour), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            context.stroke(main, with: .color(.mainContour), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
    }
}
