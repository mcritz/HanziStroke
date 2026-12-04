import SwiftUI

/// Shared drawing code for the animated and step-by-step views.
enum HanziRenderer {
    /// Wide enough to cover any stroke's outline when drawn along its median.
    static let revealWidth: CGFloat = 180
    /// Narrower, for strokes in several parts, so the line doesn't reach across to a
    /// neighbouring section of the same stroke. Matches AnimCJK, the source of that data.
    static let splitRevealWidth: CGFloat = 128
    /// Extra outline drawn around an emphasized stroke, in grid units.
    static let emphasisWidth: CGFloat = 36

    /// Where the character's box goes in a canvas: centred and as large as fits.
    static func layout(_ character: HanziCharacter, in size: CGSize) -> (origin: CGPoint, scale: CGFloat) {
        let scale = min(size.width / character.width, size.height / HanziCharacter.gridSize)
        return (CGPoint(x: (size.width - character.width * scale) / 2,
                        y: (size.height - HanziCharacter.gridSize * scale) / 2), scale)
    }

    static func draw(_ character: HanziCharacter,
                     in context: GraphicsContext,
                     size: CGSize,
                     ghostColor: Color,
                     gridColor: Color?,
                     progress: (Int) -> Double,
                     color: (Int) -> Color,
                     emphasized: Int? = nil) {
        var ctx = context
        let (origin, scale) = layout(character, in: size)
        guard scale > 0 else { return }
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.scaleBy(x: scale, y: scale)

        if let gridColor {
            if character.usesHandwritingLines {
                // Span the whole canvas, so lines join up between neighbouring characters.
                let left = -origin.x / scale
                drawHandwritingLines(in: ctx, from: left, to: left + size.width / scale,
                                     pointsPerUnit: scale, color: gridColor)
            } else {
                drawGrid(in: ctx, pointsPerUnit: scale, color: gridColor)
            }
        }

        if let silhouette = character.silhouette {
            ctx.fill(silhouette, with: .color(ghostColor))
        }

        for index in 0..<character.strokeCount {
            let outline = character.outlines[index]
            if character.silhouette == nil {
                ctx.fill(outline, with: .color(ghostColor))
            }

            let p = progress(index)
            if p >= 1 {
                ctx.fill(outline, with: .color(color(index)))
                if index == emphasized {
                    // Thicken the stroke so it stands out without relying on colour.
                    ctx.stroke(outline, with: .color(color(index)),
                               style: StrokeStyle(lineWidth: emphasisWidth, lineJoin: .round))
                }
            } else if p > 0 {
                // Reveal the outline by drawing a thick line along the median, clipped to the outline.
                let parts = character.parts[index]
                let width = parts.count > 1 ? splitRevealWidth : revealWidth
                for part in parts {
                    if let line = part.line {
                        ctx.stroke(line.path.trimmedPath(from: 0, to: p), with: .color(color(index)), style: line.style)
                        continue
                    }
                    var clipped = ctx
                    clipped.clip(to: part.outline)
                    var median = Path()
                    median.addLines(part.median)
                    clipped.stroke(median.trimmedPath(from: 0, to: p),
                                   with: .color(color(index)),
                                   style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }

    /// Lines for Roman letters and digits: solid top line and baseline, dashed midline.
    private static func drawHandwritingLines(in ctx: GraphicsContext, from left: CGFloat, to right: CGFloat,
                                             pointsPerUnit: CGFloat, color: Color) {
        let hairline = 1 / pointsPerUnit
        func line(_ y: CGFloat) -> Path {
            Path { $0.move(to: CGPoint(x: left, y: y)); $0.addLine(to: CGPoint(x: right, y: y)) }
        }
        for y in [LatinLetters.topLine, LatinLetters.baseline] {
            ctx.stroke(line(y), with: .color(color), lineWidth: hairline * 1.5)
        }
        ctx.stroke(line(LatinLetters.midline), with: .color(color),
                   style: StrokeStyle(lineWidth: hairline, dash: [6 * hairline, 6 * hairline]))
    }

    /// 米字格 practice grid: border, centre cross and diagonals.
    private static func drawGrid(in ctx: GraphicsContext, pointsPerUnit: CGFloat, color: Color) {
        let s = HanziCharacter.gridSize
        let hairline = 1 / pointsPerUnit
        ctx.stroke(Path(CGRect(x: 0, y: 0, width: s, height: s)),
                   with: .color(color), lineWidth: hairline * 1.5)

        var guides = Path()
        guides.move(to: CGPoint(x: s / 2, y: 0)); guides.addLine(to: CGPoint(x: s / 2, y: s))
        guides.move(to: CGPoint(x: 0, y: s / 2)); guides.addLine(to: CGPoint(x: s, y: s / 2))
        guides.move(to: .zero); guides.addLine(to: CGPoint(x: s, y: s))
        guides.move(to: CGPoint(x: s, y: 0)); guides.addLine(to: CGPoint(x: 0, y: s))
        ctx.stroke(guides, with: .color(color),
                   style: StrokeStyle(lineWidth: hairline, dash: [6 * hairline, 6 * hairline]))
    }
}
