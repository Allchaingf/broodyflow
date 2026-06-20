//
//  Util.swift
//  BroodyFlow
//
//  Small shared helpers: date formatting, share sheet, PDF builder, signature pad.
//

import SwiftUI
import UIKit

// MARK: - Formatting

extension Date {
    var bfShort: String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: self)
    }
    var bfMedium: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        return f.string(from: self)
    }
    var bfDateTime: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: self)
    }
}

func pct(_ v: Double) -> String { "\(Int((v * 100).rounded()))%" }

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - PDF builder

enum PDFBuilder {
    static func build(title: String, sections: [(String, [String])]) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("BroodyFlow-Report.pdf")

        let amber = UIColor(Color(hex: "#E0982A"))
        let ink = UIColor(Color(hex: "#3A2C12"))
        let gray = UIColor(Color(hex: "#6E5A2C"))

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = 48
                let margin: CGFloat = 48

                // Header band
                amber.setFill()
                UIBezierPath(rect: CGRect(x: 0, y: 0, width: pageW, height: 8)).fill()

                let titleAttr: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 26, weight: .bold),
                    .foregroundColor: ink
                ]
                ("🐔 " + title).draw(at: CGPoint(x: margin, y: y), withAttributes: titleAttr)
                y += 38

                let sub = "Broody Flow — natural hatch report · \(Date().bfMedium)"
                sub.draw(at: CGPoint(x: margin, y: y), withAttributes: [
                    .font: UIFont.systemFont(ofSize: 12, weight: .regular),
                    .foregroundColor: gray
                ])
                y += 30

                for (heading, lines) in sections {
                    if y > pageH - 90 { ctx.beginPage(); y = 48 }
                    amber.setFill()
                    UIBezierPath(roundedRect: CGRect(x: margin, y: y, width: pageW - margin * 2, height: 26), cornerRadius: 6).fill()
                    heading.draw(at: CGPoint(x: margin + 10, y: y + 5), withAttributes: [
                        .font: UIFont.systemFont(ofSize: 14, weight: .bold),
                        .foregroundColor: UIColor.white
                    ])
                    y += 36
                    for line in lines {
                        if y > pageH - 60 { ctx.beginPage(); y = 48 }
                        ("•  " + line).draw(at: CGPoint(x: margin + 6, y: y), withAttributes: [
                            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
                            .foregroundColor: ink
                        ])
                        y += 20
                    }
                    y += 14
                }

                let footer = "Generated locally on this device. No account · No cloud."
                footer.draw(at: CGPoint(x: margin, y: pageH - 40), withAttributes: [
                    .font: UIFont.systemFont(ofSize: 10, weight: .regular),
                    .foregroundColor: gray
                ])
            }
            return url
        } catch {
            return nil
        }
    }
}

// MARK: - Signature pad

struct SignaturePad: View {
    @Binding var points: [CGPointCodable]
    @State private var current: [CGPoint] = []

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14).fill(BF.bgSoft)
            RoundedRectangle(cornerRadius: 14).stroke(BF.border, lineWidth: 1)

            // Persisted strokes (-1,-1 acts as a pen-up break between strokes)
            Path { p in
                var penUp = true
                for c in points {
                    let pt = c.cg
                    if pt.x == -1 && pt.y == -1 { penUp = true; continue }
                    if penUp { p.move(to: pt); penUp = false }
                    else { p.addLine(to: pt) }
                }
            }
            .stroke(BF.textPrimary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

            if points.isEmpty {
                Text("Sign here with your finger")
                    .font(.bfCaption()).foregroundColor(BF.textMuted)
            }
        }
        .frame(height: 150)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { v in
                    points.append(CGPointCodable(v.location))
                }
                .onEnded { _ in
                    // Break marker so separate strokes don't connect.
                    points.append(CGPointCodable(CGPoint(x: -1, y: -1)))
                }
        )
    }
}
