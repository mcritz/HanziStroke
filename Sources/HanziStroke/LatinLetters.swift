import SwiftUI

extension HanziCharacter {
    /// Stroke order for a letter A–Z or a–z in upright print, or `nil` for anything else.
    ///
    /// The pencil lifts only to avoid retracing a line or to jump to a new spot. Schools teach
    /// different letterforms and stroke orders, so check these against the one you follow.
    /// The shapes were drawn for this package and share its MIT license.
    public static func latinLetter(_ letter: Character) -> HanziCharacter? {
        LatinLetters.all[String(letter)]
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
    }

    static let all: [String: HanziCharacter] = {
        guard let url = Bundle.module.url(forResource: "LatinLetters", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else {
            assertionFailure("LatinLetters.json is missing or malformed")
            return [:]
        }
        var result: [String: HanziCharacter] = [:]
        for (letter, strokes) in file.letters {
            guard let lines = try? strokes.map({ try SVGPathParser.parse($0) { CGPoint(x: $0, y: $1) } }) else {
                assertionFailure("Bad path data for \(letter)")
                continue
            }
            var character = HanziCharacter(character: letter, lines: lines, lineWidth: file.lineWidth)
            character.usesHandwritingLines = true
            result[letter] = character
        }
        return result
    }()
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
