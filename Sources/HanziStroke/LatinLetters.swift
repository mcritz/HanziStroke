import SwiftUI

extension HanziCharacter {
    /// Stroke order for a letter A–Z or a–z in upright print, or `nil` for anything else.
    ///
    /// The pencil lifts only to avoid retracing a line or to jump to a new spot. Schools teach
    /// different letterforms and stroke orders, so check these against the one you follow.
    /// The shapes were drawn for this package and share its MIT license.
    public static func latinLetter(_ letter: Character) -> HanziCharacter? {
        LatinLetters.all.letters[String(letter)]
    }

    /// Stroke order for a digit 0–9 in the same style as ``latinLetter(_:)``, or `nil` for
    /// anything else. Digits are narrower than a square (see ``width``), so views placed side
    /// by side with no spacing read as one number.
    public static func digit(_ digit: Character) -> HanziCharacter? {
        LatinLetters.all.digits[String(digit)]
    }
}

enum LatinLetters {
    /// Where the letters sit in the 1024×1024 box.
    static let topLine: CGFloat = 150
    static let midline: CGFloat = 450
    static let baseline: CGFloat = 750

    private struct File: Decodable {
        let lineWidth: Double
        let letters: [String: [String]]
        let digitWidth: Double
        let digits: [String: [String]]
    }

    static let all: (letters: [String: HanziCharacter], digits: [String: HanziCharacter]) = {
        guard let url = Bundle.module.url(forResource: "LatinLetters", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else {
            assertionFailure("LatinLetters.json is missing or malformed")
            return ([:], [:])
        }
        return (characters(file.letters, lineWidth: file.lineWidth, width: HanziCharacter.gridSize),
                characters(file.digits, lineWidth: file.lineWidth, width: file.digitWidth))
    }()

    private static func characters(_ source: [String: [String]], lineWidth: Double,
                                   width: CGFloat) -> [String: HanziCharacter] {
        var result: [String: HanziCharacter] = [:]
        for (letter, strokes) in source {
            guard let lines = try? strokes.map({ try SVGPathParser.parse($0) { CGPoint(x: $0, y: $1) } }) else {
                assertionFailure("Bad path data for \(letter)")
                continue
            }
            var character = HanziCharacter(character: letter, lines: lines, lineWidth: lineWidth)
            character.width = width
            character.usesHandwritingLines = true
            result[letter] = character
        }
        return result
    }
}

extension Path {
    /// Points along the path, with curves approximated by short segments.
    var flattenedPoints: [CGPoint] {
        var points: [CGPoint] = []
        cgPath.flattened(threshold: 1).applyWithBlock { element in
            switch element.pointee.type {
            case .moveToPoint, .addLineToPoint: points.append(element.pointee.points[0])
            default: break
            }
        }
        return points
    }
}
