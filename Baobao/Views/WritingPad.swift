import PencilKit
import SwiftUI

/// A square to write one character in, by Apple Pencil or finger, over a 米 guide. Nothing checks it: it is there
/// to compare by eye with the answer.
struct WritingPad: View {
    @Binding var drawing: PKDrawing
    /// A character shown faintly underneath, to write over.
    var trace: String? = nil
    /// When given, a switch in the corner turns the faint character on and off.
    var tracing: Binding<Bool>? = nil
    @State private var outline: [GlyphShape] = []

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Guide()
                .stroke(Ink.cardEdge, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                .padding(8)
            if trace != nil {
                ZStack { ForEach(outline.indices, id: \.self) { outline[$0].fill(Ink.separator) } }.padding(8)
            }
            InkCanvas(drawing: $drawing)
            if let tracing {
                Button { tracing.wrappedValue.toggle() } label: {
                    // In colour while the faint character shows, grey while it's hidden.
                    IconView(icon: .trace, size: 22).saturation(tracing.wrappedValue ? 1 : 0).opacity(tracing.wrappedValue ? 1 : 0.55).corner()
                }
                .buttonStyle(.press)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Trace")
                .accessibilityAddTraits(tracing.wrappedValue ? .isSelected : [])
            }
            if !drawing.strokes.isEmpty {
                Button { drawing = PKDrawing() } label: { IconView(icon: .trash, size: 20).corner() }
                    .buttonStyle(.press)
                    .accessibilityLabel("Clear writing")
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .background(Ink.fill, in: .rect(cornerRadius: 22, style: .continuous))
        .clipShape(.rect(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Writing area")
        .task(id: trace) { outline = []; if let trace { outline = (try? await StrokeStore.load(trace).outlines) ?? [] } }
    }

    /// The characters to write: the headword's hanzi, without a bracketed part (笔记本（电脑） is 笔记本) or punctuation.
    static func characters(_ hanzi: String) -> [String] {
        hanzi.prefix { $0 != "（" && $0 != "(" }.filter { $0.unicodeScalars.allSatisfy { $0.properties.isIdeographic } }.map(String.init)
    }

    /// The writing, cropped to what was drawn. Rendered in the given appearance, as PencilKit shows dark ink light in dark mode.
    static func image(_ drawing: PKDrawing, dark: Bool) -> UIImage {
        var image = UIImage()
        UITraitCollection(userInterfaceStyle: dark ? .dark : .light).performAsCurrent {
            image = drawing.image(from: drawing.bounds.insetBy(dx: -6, dy: -6), scale: 2)
        }
        return image
    }
}

private extension View {
    /// A small key in a corner of the pad, on a round of paper so it reads over the guide and the writing.
    func corner() -> some View { padding(6).background(Ink.paper, in: .circle).padding(6) }
}

/// The square's border, a cross and the diagonals.
private struct Guide: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(r)
        p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.move(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        return p
    }
}

private struct InkCanvas: UIViewRepresentable {
    @Binding var drawing: PKDrawing

    func makeUIView(context: Context) -> PKCanvasView {
        let v = Canvas()
        v.backgroundColor = .clear
        v.isOpaque = false
        v.isScrollEnabled = false
        // A finger writes too: on iPhone there's no Pencil.
        v.drawingPolicy = .anyInput
        v.tool = PKInkingTool(.pen, color: .label, width: 8)
        v.drawing = drawing
        v.delegate = context.coordinator
        return v
    }

    func updateUIView(_ v: PKCanvasView, context: Context) {
        context.coordinator.drawing = $drawing
        if v.drawing != drawing { v.drawing = drawing }
    }

    func makeCoordinator() -> Coordinator { Coordinator(drawing: $drawing) }

    /// Holds the page still while a stroke is drawn: in a scrolling sheet a downward stroke would scroll it instead.
    final class Canvas: PKCanvasView {
        private weak var page: UIScrollView?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            var v = superview
            while let s = v, !(s is UIScrollView) { v = s.superview }
            page = v as? UIScrollView
            // Otherwise the page gets a moment to start scrolling before the canvas hears the touch.
            page?.delaysContentTouches = false
        }
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { page?.isScrollEnabled = false; super.touchesBegan(touches, with: event) }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { page?.isScrollEnabled = true; super.touchesEnded(touches, with: event) }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { page?.isScrollEnabled = true; super.touchesCancelled(touches, with: event) }
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var drawing: Binding<PKDrawing>
        init(drawing: Binding<PKDrawing>) { self.drawing = drawing }
        func canvasViewDrawingDidChange(_ v: PKCanvasView) { if drawing.wrappedValue != v.drawing { drawing.wrappedValue = v.drawing } }
    }
}
