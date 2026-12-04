import XCTest
import SwiftUI
@testable import HanziStroke

final class LatinLetterTests: XCTestCase {
    func testEveryLetterHasItsStrokes() throws {
        let counts = "A3 B2 C1 D2 E4 F3 G1 H3 I3 J2 K2 L1 M2 N2 O1 P2 Q2 R3 S1 T2 U1 V1 W1 X2 Y2 Z1 "
            + "a2 b2 c1 d2 e1 f2 g2 h2 i2 j2 k2 l1 m3 n2 o1 p2 q2 r2 s1 t2 u2 v1 w1 x2 y2 z1"
        let entries = counts.split(separator: " ")
        XCTAssertEqual(entries.count, 52)
        let box = CGRect(x: 0, y: 0, width: HanziCharacter.gridSize, height: HanziCharacter.gridSize)
        for entry in entries {
            let c = try XCTUnwrap(HanziCharacter.latinLetter(entry.first!), "\(entry)")
            XCTAssertEqual(c.strokeCount, Int(entry.dropFirst()), "\(entry)")
            XCTAssertTrue(c.outlines.allSatisfy { box.contains($0.boundingRect) }, "\(entry) leaves the box")
            XCTAssertTrue(c.medians.allSatisfy { $0.count >= 2 }, "\(entry)")
        }
    }

    func testOtherCharactersHaveNoLetter() {
        for c: Character in ["1", "é", "書", " "] { XCTAssertNil(HanziCharacter.latinLetter(c)) }
    }

    func testLinesKeepDirectionAndSurviveReordering() throws {
        let a = try XCTUnwrap(HanziCharacter.latinLetter("A"))
        XCTAssertEqual(a.medians[0].first, CGPoint(x: 512, y: 150))
        XCTAssertEqual(a.medians[0].last, CGPoint(x: 282, y: 750))
        let reordered = a.reordered([2, 0, 1])
        XCTAssertEqual(reordered.medians[1].first, CGPoint(x: 512, y: 150))
        XCTAssertTrue(reordered.parts.allSatisfy { $0[0].line != nil })
        XCTAssertNotNil(reordered.silhouette)
        XCTAssertTrue(reordered.usesHandwritingLines)
    }
}
