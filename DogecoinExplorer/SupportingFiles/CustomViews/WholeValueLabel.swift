//
//  WholeValueLabel.swift
//  DogecoinExplorer
//

import UIKit

/// A whole hash or address, where it is the subject of the screen: monospaced, and cut into lines of the same
/// length, so that the last line is never a few characters long. `text` stays the whole value.
final class WholeValueLabel: UILabel {
    init(style: UIFont.TextStyle, color: UIColor = .white) {
        super.init(frame: .zero)
        font = .monospaced(style: style)
        adjustsFontForContentSizeCategory = true
        textColor = color
        numberOfLines = 0
        lineBreakMode = .byCharWrapping
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    /// The lines the value takes in `width`.
    func lines(forWidth width: CGFloat) -> [String] {
        let character = ("0" as NSString).size(withAttributes: [.font: font as Any]).width
        guard character > 0, width.isFinite else { return [text ?? ""] }
        return (text ?? "").balancedLines(maxLength: Int((width + 0.5) / character))
    }

    // the size of the label and what it draws both come from the balanced lines
    override func textRect(forBounds bounds: CGRect, limitedToNumberOfLines numberOfLines: Int) -> CGRect {
        let size = drawnText(forWidth: bounds.width).boundingRect(
            with: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).size
        let width = min(ceil(size.width), bounds.width)
        let x: CGFloat
        switch textAlignment {
        case .center: x = bounds.minX + (bounds.width - width) / 2
        case .right: x = bounds.maxX - width
        default: x = bounds.minX
        }
        return CGRect(x: x, y: bounds.minY, width: width, height: ceil(size.height))
    }

    override func drawText(in rect: CGRect) {
        let text = drawnText(forWidth: rect.width)
        let size = text.boundingRect(with: rect.size, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).size
        // in the middle of a label taller than its lines
        let origin = CGPoint(x: rect.minX, y: rect.minY + max(0, (rect.height - ceil(size.height)) / 2))
        text.draw(with: CGRect(origin: origin, size: CGSize(width: rect.width, height: ceil(size.height))),
                  options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
    }

    private func drawnText(forWidth width: CGFloat) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = textAlignment
        paragraph.lineBreakMode = .byClipping
        return NSAttributedString(string: lines(forWidth: width).joined(separator: "\n"), attributes: [
            .font: font as Any, .foregroundColor: textColor as Any, .paragraphStyle: paragraph,
        ])
    }
}

extension String {
    /// The text in as few lines of at most `maxLength` characters as it takes, all of the same length or one
    /// shorter: 64 characters in lines of at most 61 are 32 and 32, not 61 and 3.
    func balancedLines(maxLength: Int) -> [String] {
        guard maxLength > 0, count > maxLength else { return [self] }
        let lineCount = (count + maxLength - 1) / maxLength
        let (length, longer) = count.quotientAndRemainder(dividingBy: lineCount)
        var lines: [String] = []
        var start = startIndex
        for line in 0..<lineCount {
            let end = index(start, offsetBy: length + (line < longer ? 1 : 0))
            lines.append(String(self[start..<end]))
            start = end
        }
        return lines
    }
}
