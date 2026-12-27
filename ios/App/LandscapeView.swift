import LinienCore
import MetalKit
import SwiftUI

struct LandscapeView: UIViewRepresentable {
    let daypart: Daypart
    let rainy: Bool
    let still: Bool
    let paused: Bool
    let onTap: () -> Void

    func makeCoordinator() -> LandscapeRenderer { LandscapeRenderer() }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        // Two pixels per point look the same here and cost less than half the work of three
        view.contentScaleFactor = 2
        view.preferredFramesPerSecond = ProcessInfo.processInfo.isLowPowerModeEnabled ? 30 : 60
        context.coordinator.attach(to: view)
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        let renderer = context.coordinator
        renderer.palette = Palette(daypart)
        renderer.rainy = rainy
        renderer.still = still
        renderer.onTap = onTap
        view.isPaused = paused || still
        view.enableSetNeedsDisplay = still
        if still { view.setNeedsDisplay() }
    }
}

struct Palette {
    var low, high, sky: SIMD3<Float>

    init(_ daypart: Daypart) {
        switch daypart {
        case .tag: (low, high, sky) = ([0.05, 0.38, 0.55], [0.45, 0.98, 0.78], [0.04, 0.17, 0.26])
        case .abend: (low, high, sky) = ([0.38, 0.18, 0.75], [1, 0.55, 0.42], [0.30, 0.09, 0.24])
        case .nacht: (low, high, sky) = ([0.20, 0.22, 0.80], [0.35, 0.85, 1], [0.09, 0.08, 0.30])
        }
    }
}

private struct Uniforms {
    var frame, view, low, high, sky: SIMD4<Float>
    var taps: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)
}

final class LandscapeRenderer: NSObject, MTKViewDelegate {
    var palette = Palette(.nacht)
    var rainy = false
    var still = false
    var onTap: () -> Void = {}

    private var queue: MTLCommandQueue?
    private var pipeline: MTLRenderPipelineState?
    private var mix: Palette?
    private var time: Float = 0
    private var last: CFTimeInterval?
    private var wet: Float = 0
    private var look: Float = 0
    private var aim: Float = 0
    private var taps = [SIMD4<Float>](repeating: [0, 0, -99, 0], count: 4)
    private var nextTap = 0

    func attach(to view: MTKView) {
        view.delegate = self
        view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
        view.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(dragged)))
        guard let device = view.device, let library = device.makeDefaultLibrary() else { return }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "landscapeVertex")
        descriptor.fragmentFunction = library.makeFunction(name: "landscapeFragment")
        descriptor.colorAttachments[0].pixelFormat = view.colorPixelFormat
        pipeline = try? device.makeRenderPipelineState(descriptor: descriptor)
        queue = device.makeCommandQueue()
    }

    @objc private func tapped(_ gesture: UITapGestureRecognizer) {
        onTap()
        guard let view = gesture.view else { return }
        let unit = view.bounds.width / 390
        let point = gesture.location(in: view)
        let x = Float(point.x / unit), y = Float(point.y / unit)
        guard y > 270 else { return }
        let depth = 2.75 * 430 / (y - 250)
        taps[nextTap] = [(x - 195) * depth / 430 + look * 1.6, time * 0.55 + depth, time, 0]
        nextTap = (nextTap + 1) % taps.count
    }

    @objc private func dragged(_ gesture: UIPanGestureRecognizer) {
        guard let view = gesture.view else { return }
        let active = gesture.state == .began || gesture.state == .changed
        aim = active ? Float(gesture.location(in: view).x / view.bounds.width) - 0.5 : 0
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        if view.enableSetNeedsDisplay { view.setNeedsDisplay() }
    }

    func draw(in view: MTKView) {
        guard let pipeline, let queue, view.drawableSize.width > 0,
              let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let buffer = queue.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }

        // Own clock: the landscape continues where it stopped instead of jumping after a pause
        let now = CACurrentMediaTime()
        time += Float(min(now - (last ?? now), 0.1))
        last = now

        let ease: Float = still ? 1 : 0.045
        var current = mix ?? palette
        current.low += (palette.low - current.low) * ease
        current.high += (palette.high - current.high) * ease
        current.sky += (palette.sky - current.sky) * ease
        mix = current
        wet += ((rainy ? 1 : 0) - wet) * ease
        look += (aim - look) * 0.03
        let rise = still ? 1 : 1 - pow(1 - min(1, time / 2.8), 3)

        let unit = Float(view.drawableSize.width) / 390
        var uniforms = Uniforms(
            frame: [still ? 2 : time, rise, wet, look],
            view: [unit, Float(view.drawableSize.height) / unit, 0, 0],
            low: SIMD4(current.low, 0), high: SIMD4(current.high, 0), sky: SIMD4(current.sky, 0),
            taps: (taps[0], taps[1], taps[2], taps[3]))

        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }
}
