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
    /// False while the card is flipped to its back, so the floating tool picker hides.
    var active: Bool = true
    @State private var outline: [GlyphShape] = []

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Guide()
                .stroke(Ink.cardEdge, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                .padding(8)
            if trace != nil {
                ZStack { ForEach(outline.indices, id: \.self) { outline[$0].fill(Ink.separator) } }.padding(8)
            }
            InkCanvas(drawing: $drawing, active: active)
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
    var active: Bool

    func makeUIView(context: Context) -> Container {
        let c = Container()
        let v = c.canvas
        v.backgroundColor = .clear
        v.isOpaque = false
        v.isScrollEnabled = false
        // A finger writes too: on iPhone there's no Pencil.
        v.drawingPolicy = .anyInput
        v.drawing = drawing
        v.delegate = context.coordinator
        return c
    }

    func updateUIView(_ c: Container, context: Context) {
        context.coordinator.drawing = $drawing
        if c.canvas.drawing != drawing { c.canvas.drawing = drawing }
        c.canvas.setPickerActive(active)
    }

    func makeCoordinator() -> Coordinator { Coordinator(drawing: $drawing) }

    /// One shared PKToolPicker per window so multiple character squares share the chosen pen, brush, or eraser.
    @MainActor private enum Picker {
        private static let byWindow = NSMapTable<UIWindow, PKToolPicker>.weakToStrongObjects()
        static func forWindow(_ window: UIWindow) -> PKToolPicker {
            if let existing = byWindow.object(forKey: window) { return existing }
            let picker = PKToolPicker(toolItems: [
                PKToolPickerInkingItem(type: .pen),
                PKToolPickerInkingItem(type: .monoline),
                PKToolPickerInkingItem(type: .marker),
                PKToolPickerEraserItem(type: .vector),
                PKToolPickerInkingItem(type: .pencil),
                PKToolPickerLassoItem(),
                PKToolPickerRulerItem(),
            ])
            byWindow.setObject(picker, forKey: window)
            return picker
        }
    }

    /// Keeps the canvas in a fixed 300×300 coordinate space and scales the view to fit,
    /// so resizing (keyboard, sidebar, rotation) never shifts or clips existing strokes.
    final class Container: UIView {
        static let canonical: CGFloat = 300
        let canvas = Canvas()
        private var lastSize: CGSize = .zero

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .clear
            canvas.bounds = CGRect(x: 0, y: 0, width: Self.canonical, height: Self.canonical)
            addSubview(canvas)
        }
        required init?(coder: NSCoder) { fatalError() }

        override func layoutSubviews() {
            super.layoutSubviews()
            let side = min(bounds.width, bounds.height)
            guard side > 0, bounds.size != lastSize else { return }
            lastSize = bounds.size
            let scale = side / Self.canonical
            canvas.center = CGPoint(x: bounds.midX, y: bounds.midY)
            canvas.transform = CGAffineTransform(scaleX: scale, y: scale)
        }
    }

    /// Holds the page still while a stroke is drawn: in a scrolling sheet a downward stroke would scroll it instead.
    final class Canvas: PKCanvasView {
        private weak var page: UIScrollView?
        private weak var activePicker: PKToolPicker?
        private var isActive = true

        override func willMove(toWindow newWindow: UIWindow?) {
            super.willMove(toWindow: newWindow)
            if newWindow == nil, let picker = activePicker {
                picker.setVisible(false, forFirstResponder: self)
                picker.removeObserver(self)
                resignFirstResponder()
                activePicker = nil
            }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            var v = superview
            while let s = v, !(s is UIScrollView) { v = s.superview }
            page = v as? UIScrollView
            // Otherwise the page gets a moment to start scrolling before the canvas hears the touch.
            page?.delaysContentTouches = false

            guard let window else { return }
            let picker = Picker.forWindow(window)
            activePicker = picker
            picker.addObserver(self)
            applyPickerActive(isActive)
        }

        func setPickerActive(_ active: Bool) {
            guard active != isActive else { return }
            isActive = active
            applyPickerActive(active)
        }

        private func applyPickerActive(_ active: Bool) {
            guard let picker = activePicker else { return }
            picker.setVisible(active, forFirstResponder: self)
            if active {
                if window?.firstResponderTextInput == nil && !isFirstResponder {
                    becomeFirstResponder()
                }
            } else if isFirstResponder {
                resignFirstResponder()
            }
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            page?.isScrollEnabled = false
            if isActive && !isFirstResponder { becomeFirstResponder() }
            super.touchesBegan(touches, with: event)
        }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { page?.isScrollEnabled = true; super.touchesEnded(touches, with: event) }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { page?.isScrollEnabled = true; super.touchesCancelled(touches, with: event) }
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var drawing: Binding<PKDrawing>
        init(drawing: Binding<PKDrawing>) { self.drawing = drawing }
        func canvasViewDrawingDidChange(_ v: PKCanvasView) { if drawing.wrappedValue != v.drawing { drawing.wrappedValue = v.drawing } }
    }
}

private extension UIWindow {
    /// True when a text field is currently focused, so the writing pad doesn't steal focus from the pinyin keyboard.
    var firstResponderTextInput: UIView? {
        func find(in view: UIView) -> UIView? {
            if view.isFirstResponder && (view is UITextField || view is UITextView) { return view }
            for sub in view.subviews { if let found = find(in: sub) { return found } }
            return nil
        }
        return find(in: self)
    }
}
