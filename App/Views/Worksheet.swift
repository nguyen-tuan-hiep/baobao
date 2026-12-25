import PDFKit
import SwiftUI

/// A printable handwriting sheet for one lesson, or a whole level lesson by lesson: each word, then
/// one row of practice boxes per character, starting with one in ink and three faint to trace over, the rest empty.
enum Worksheet {
    static let page = CGRect(x: 0, y: 0, width: 595, height: 842) // A4 in points
    private static let margin: CGFloat = 36
    private static let perRow = 18
    private static let box: CGFloat = 72 / 2.54 // 1 cm in points, so a row of 18 fits the A4 width
    private static let rowsPerChar = 1
    private static let traced = 3

    static func pdf(_ lesson: Lesson, level: Int) -> Data {
        pdf(sections: [(nil, lesson.words)])
    }

    /// Every word of a level, each lesson under its own heading.
    static func pdf(_ book: Book) -> Data {
        pdf(sections: book.lessons.map { ("Lesson \($0.number) · \($0.title)  \($0.translation)", $0.words) })
    }

    private static func pdf(sections: [(heading: String?, words: [Word])]) -> Data {
        let width = page.width - margin * 2
        let ink = UIColor(hex: 0x1d1b18), faint = UIColor(hex: 0x1d1b18, alpha: 0.16), grid = UIColor(hex: 0xd98880) // #c0392b at 60%, opaque so shared box edges don't darken
        let han = UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: "LXGW WenKai GB"]), size: box * 0.72)

        return UIGraphicsPDFRenderer(bounds: page).pdfData { pdf in
            var y = CGFloat.infinity
            var pageNo = 0
            func newPage() {
                pdf.beginPage(); pageNo += 1
                y = margin
                draw("\(pageNo)", .systemFont(ofSize: 9), .gray, at: CGPoint(x: page.midX - 3, y: page.height - margin + 10))
            }

            let label: CGFloat = 16
            let block = box * CGFloat(rowsPerChar)
            for section in sections {
            var first = section.heading != nil
            for word in section.words {
                // Han characters only, so "一点儿" gets three rows and punctuation none.
                let chars = word.hanzi.filter { $0.unicodeScalars.allSatisfy { $0.properties.isIdeographic } }
                guard !chars.isEmpty else { continue }
                // A lesson heading stays with its first word.
                let top: CGFloat = first ? 30 : 0
                // The label stays with its first character; each character's rows stay on one page.
                if y + top + label + block > page.height - margin { newPage() }
                if first, let h = section.heading {
                    if y > margin + 1 { y += 8 }
                    draw(h, .systemFont(ofSize: 13, weight: .bold), ink, at: CGPoint(x: margin, y: y), width: width)
                    y += 22
                    first = false
                }
                draw("\(word.hanzi)  \(word.pinyin)  ·  \(word.meaning)", .systemFont(ofSize: 10, weight: .medium), ink, at: CGPoint(x: margin, y: y), width: width)
                y += label
                for ch in chars {
                    if y + block > page.height - margin { newPage() }
                    for row in 0..<rowsPerChar {
                    for i in 0..<perRow {
                        let r = CGRect(x: margin + CGFloat(i) * box, y: y, width: box, height: box)
                        gridBox(r, grid, pdf.cgContext)
                        if row == 0 && i <= traced {
                            let s = NSAttributedString(string: String(ch), attributes: [.font: han, .foregroundColor: i == 0 ? ink : faint])
                            let size = s.size()
                            s.draw(at: CGPoint(x: r.midX - size.width / 2, y: r.midY - size.height / 2))
                        }
                    }
                    y += box
                } }
                y += 6
            }
            }
            if pageNo == 0 { newPage() }
        }
    }

    private static func draw(_ text: String, _ font: UIFont, _ color: UIColor, at p: CGPoint, width: CGFloat? = nil) {
        let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        if let width { s.draw(with: CGRect(x: p.x, y: p.y, width: width, height: font.lineHeight), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil) }
        else { s.draw(at: p) }
    }

    /// A practice box: solid frame, dotted centre cross and inner square.
    private static func gridBox(_ r: CGRect, _ color: UIColor, _ ctx: CGContext) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(0.8); ctx.stroke(r)
        ctx.setLineWidth(0.6); ctx.setLineCap(.round); ctx.setLineDash(phase: 0, lengths: [0, 1.6])
        ctx.strokeLineSegments(between: [
            CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.midX, y: r.maxY),
            CGPoint(x: r.minX, y: r.midY), CGPoint(x: r.maxX, y: r.midY),
        ])
        ctx.stroke(r.insetBy(dx: r.width / 4, dy: r.height / 4))
        ctx.restoreGState()
    }
}

/// The sheet shown before printing: the pages as they will print, with Print and Share.
struct WorksheetPreview: View {
    /// The PDF's file name, without ".pdf".
    let name: String
    let make: @Sendable () -> Data
    init(lesson: Lesson, book: Book) { name = "\(book.name) Lesson \(lesson.number) writing"; make = { Worksheet.pdf(lesson, level: book.level) } }
    init(book: Book) { name = "\(book.name) all words writing"; make = { Worksheet.pdf(book) } }
    @State private var file: URL?

    var body: some View {
        NavigationStack {
            Group {
                if let file { PDFPreview(url: file).ignoresSafeArea(edges: .bottom) } else { Loading().frame(maxWidth: .infinity, maxHeight: .infinity) }
            }
            .background(Color(uiColor: .secondarySystemBackground))
            .navigationTitle("Writing practice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { CloseButton() }
                if let file {
                    ToolbarItem(placement: .topBarTrailing) { ShareLink(item: file) { IconView(icon: .upload, size: 26) }.accessibilityLabel("Share") }
                    ToolbarItem(placement: .topBarTrailing) { Button { print(file) } label: { IconView(icon: .printer, size: 27) }.accessibilityLabel("Print") }
                }
            }
        }
        .task {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).pdf")
            // A whole level runs to hundreds of pages: drawn off the main thread so the spinner keeps turning.
            let make = make
            try? await Task.detached { make() }.value.write(to: url)
            file = url
        }
    }

    private func print(_ url: URL) {
        let info = UIPrintInfo.printInfo()
        info.outputType = .grayscale
        info.jobName = url.deletingPathExtension().lastPathComponent
        let printer = UIPrintInteractionController.shared
        printer.printInfo = info
        printer.printingItem = url
        printer.present(animated: true)
    }
}

private struct PDFPreview: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        v.backgroundColor = .secondarySystemBackground
        v.document = PDFDocument(url: url)
        return v
    }
    func updateUIView(_ v: PDFView, context: Context) {}
}
