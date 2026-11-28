import PDFKit
import SwiftUI

/// A printable handwriting sheet for one lesson: each word, then a row of 米字格 boxes per character,
/// two rows of 米字格 boxes per character: the first starts with one in ink and three faint to trace over, the rest empty.
enum Worksheet {
    static let page = CGRect(x: 0, y: 0, width: 595, height: 842) // A4 in points
    private static let margin: CGFloat = 36
    private static let perRow = 14
    private static let rowsPerChar = 2
    private static let traced = 3

    static func pdf(_ lesson: Lesson, level: Int) -> Data {
        let width = page.width - margin * 2
        let box = width / CGFloat(perRow)
        let ink = UIColor(hex: 0x1d1b18), faint = UIColor(hex: 0x1d1b18, alpha: 0.16), grid = UIColor(hex: 0xc0392b, alpha: 0.35)
        let han = UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: "LXGW WenKai GB"]), size: box * 0.72)
        let title = UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: "LXGW WenKai GB"]), size: 22)

        return UIGraphicsPDFRenderer(bounds: page).pdfData { pdf in
            var y = CGFloat.infinity
            var pageNo = 0
            func newPage() {
                pdf.beginPage(); pageNo += 1
                y = margin
                if pageNo == 1 {
                    draw("HSK \(level) · Lesson \(lesson.number)", .systemFont(ofSize: 10, weight: .semibold), .gray, at: CGPoint(x: margin, y: y))
                    y += 16
                    draw("\(lesson.title)  \(lesson.titlePinyin)", title, ink, at: CGPoint(x: margin, y: y))
                    y += 32
                    draw("Name ____________________     Date ____________", .systemFont(ofSize: 10), .gray, at: CGPoint(x: margin, y: y))
                    y += 26
                }
                draw("\(pageNo)", .systemFont(ofSize: 9), .gray, at: CGPoint(x: page.midX - 3, y: page.height - margin + 10))
            }

            for word in lesson.words {
                // Han characters only, so "一点儿" gets three rows and punctuation none.
                let chars = word.hanzi.filter { $0.unicodeScalars.allSatisfy { $0.properties.isIdeographic } }
                guard !chars.isEmpty else { continue }
                let label: CGFloat = 20
                let block = box * CGFloat(rowsPerChar)
                // The label stays with its first character; each character's rows stay on one page.
                if y + label + block > page.height - margin { newPage() }
                draw("\(word.hanzi)  \(word.pinyin)  ·  \(word.meaning)", .systemFont(ofSize: 11, weight: .medium), ink, at: CGPoint(x: margin, y: y), width: width)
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
                y += 10
            }
            if pageNo == 0 { newPage() }
        }
    }

    private static func draw(_ text: String, _ font: UIFont, _ color: UIColor, at p: CGPoint, width: CGFloat? = nil) {
        let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        if let width { s.draw(with: CGRect(x: p.x, y: p.y, width: width, height: font.lineHeight), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil) }
        else { s.draw(at: p) }
    }

    /// A 米字格: solid frame, dashed centre lines and diagonals.
    private static func gridBox(_ r: CGRect, _ color: UIColor, _ ctx: CGContext) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(0.8); ctx.stroke(r)
        ctx.setLineWidth(0.4); ctx.setLineDash(phase: 0, lengths: [2, 2])
        ctx.strokeLineSegments(between: [
            CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.midX, y: r.maxY),
            CGPoint(x: r.minX, y: r.midY), CGPoint(x: r.maxX, y: r.midY),
            CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY),
            CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.minX, y: r.maxY),
        ])
        ctx.restoreGState()
    }
}

/// The sheet shown before printing: the pages as they will print, with Print and Share.
struct WorksheetPreview: View {
    let lesson: Lesson
    let level: Int
    @Environment(\.dismiss) private var dismiss
    @State private var file: URL?

    var body: some View {
        NavigationStack {
            Group {
                if let file { PDFPreview(url: file).ignoresSafeArea(edges: .bottom) } else { ProgressView() }
            }
            .background(Color(uiColor: .secondarySystemBackground))
            .navigationTitle("Writing practice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Close", systemImage: "xmark") { dismiss() } }
                if let file {
                    ToolbarItem(placement: .topBarTrailing) { ShareLink(item: file) }
                    ToolbarItem(placement: .topBarTrailing) { Button("Print", systemImage: "printer") { print(file) } }
                }
            }
        }
        .task {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("HSK \(level) Lesson \(lesson.number) writing.pdf")
            try? Worksheet.pdf(lesson, level: level).write(to: url)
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
