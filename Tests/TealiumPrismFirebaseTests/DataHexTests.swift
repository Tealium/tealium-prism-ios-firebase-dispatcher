//
//  DataHexTests.swift
//  TealiumPrismFirebaseTests
//
//  Created by Sebastian Krajna on 25/11/2026.
//  Copyright © 2026 Tealium. All rights reserved.
//

import XCTest

@testable import TealiumPrismFirebase

final class DataHexTests: XCTestCase {

    // MARK: - Valid Input

    func test_init_decodes_lowercase_uppercase_and_mixed_case_digits() {
        let expected = Data([0x00, 0x0f, 0xa5, 0xff])

        XCTAssertEqual(Data(hexEncoded: "000fa5ff"), expected)
        XCTAssertEqual(Data(hexEncoded: "000FA5FF"), expected)
        XCTAssertEqual(Data(hexEncoded: "000fA5Ff"), expected)
    }

    func test_init_with_empty_string_returns_empty_data() {
        XCTAssertEqual(Data(hexEncoded: ""), Data())
    }

    func test_init_decodes_every_byte_value_in_lowercase_and_uppercase() {
        let bytes = Data(UInt8.min...UInt8.max)

        XCTAssertEqual(Data(hexEncoded: hex(bytes, uppercase: false)), bytes)
        XCTAssertEqual(Data(hexEncoded: hex(bytes, uppercase: true)), bytes)
    }

    // MARK: - Invalid Input

    func test_init_with_odd_length_returns_nil() {
        let digest = hex(Data(0..<32), uppercase: false)

        XCTAssertNil(Data(hexEncoded: "a"))
        XCTAssertNil(Data(hexEncoded: "abc"))
        XCTAssertNil(Data(hexEncoded: String(digest.dropLast())))
        XCTAssertNil(Data(hexEncoded: digest + "0"))
    }

    func test_init_with_non_hex_digit_returns_nil() {
        XCTAssertNil(Data(hexEncoded: "0g"))
        XCTAssertNil(Data(hexEncoded: "g0"))
        XCTAssertNil(Data(hexEncoded: "0G"))
        XCTAssertNil(Data(hexEncoded: "é"))  // One character, two UTF-8 bytes, neither a hex digit
        XCTAssertNil(Data(hexEncoded: "éé"))
    }

    func test_init_with_whitespace_returns_nil() {
        XCTAssertNil(Data(hexEncoded: "  "))
        XCTAssertNil(Data(hexEncoded: " 0f"))
        XCTAssertNil(Data(hexEncoded: "0f "))
        XCTAssertNil(Data(hexEncoded: "0 f"))
        XCTAssertNil(Data(hexEncoded: "0f\n"))
        XCTAssertNil(Data(hexEncoded: "0f\r\n"))
        XCTAssertNil(Data(hexEncoded: "\t0"))
    }

    func test_init_rejects_sign_that_uint8_radix_accepts() {
        // `UInt8("+f", radix: 16)` is 15 and `UInt8("-0", radix: 16)` is 0, so the decoder has to reject the sign itself.
        XCTAssertNil(Data(hexEncoded: "+f"))
        XCTAssertNil(Data(hexEncoded: "-f"))
        XCTAssertNil(Data(hexEncoded: "+0"))
        XCTAssertNil(Data(hexEncoded: "-0"))
    }

    func test_init_rejects_sign_in_a_later_pair() {
        XCTAssertNil(Data(hexEncoded: "00+f"))
        XCTAssertNil(Data(hexEncoded: "00-0"))
        XCTAssertNil(Data(hexEncoded: "0000+f00"))
    }

    func test_init_rejects_sign_after_a_digit() {
        XCTAssertNil(Data(hexEncoded: "f+"))
        XCTAssertNil(Data(hexEncoded: "0-"))
        XCTAssertNil(Data(hexEncoded: "0+f0"))
    }

    func test_init_rejects_0x_prefix() {
        XCTAssertNil(Data(hexEncoded: "0x"))
        XCTAssertNil(Data(hexEncoded: "0xff"))
        XCTAssertNil(Data(hexEncoded: "0Xff"))
        XCTAssertNil(Data(hexEncoded: "ff0xff"))
    }

    func test_init_rejects_fullwidth_digits() {
        // "１１" and "ＡＦ": `Character.isHexDigit` is true for these, but they aren't ASCII.
        XCTAssertNil(Data(hexEncoded: "\u{FF11}\u{FF11}"))
        XCTAssertNil(Data(hexEncoded: "\u{FF21}\u{FF26}"))
        XCTAssertNil(Data(hexEncoded: "0\u{FF11}"))
    }

    func test_init_rejects_digits_with_combining_marks() {
        XCTAssertNil(Data(hexEncoded: "0f\u{301}"))
        XCTAssertNil(Data(hexEncoded: "0\u{301}f"))
        XCTAssertNil(Data(hexEncoded: "0f\u{301}0"))
        XCTAssertNil(Data(hexEncoded: "+\u{301}f"))
    }

    func test_init_rejects_an_invalid_character_at_any_position() {
        // Starts with "0001", so replacing the second character with "x" also covers a "0x" prefix.
        let valid = Array(hex(Data(0..<32), uppercase: false))
        let invalidCharacters: [Character] = ["g", "+", "-", " ", "x", "\n", "_", "\u{FF11}"]

        for invalid in invalidCharacters {
            for offset in valid.indices {
                var characters = valid
                characters[offset] = invalid
                XCTAssertNil(
                    Data(hexEncoded: String(characters)),
                    "Accepted \(invalid.debugDescription) at offset \(offset)"
                )
            }
        }
    }

    // MARK: - Exhaustive

    /// Checks every pair of the first 256 Unicode scalars, which include all of ASCII:
    /// a pair decodes only if both scalars are hexadecimal digits, and then to the right byte.
    func test_init_decodes_a_pair_only_when_both_characters_are_hex_digits() {
        let scalars = (UInt8.min...UInt8.max).map(Unicode.Scalar.init)
        var mismatches: [String] = []
        var decodedCount = 0

        for high in scalars {
            for low in scalars {
                var expected: Data?
                if let highValue = Self.hexDigitValues[high], let lowValue = Self.hexDigitValues[low] {
                    expected = Data([highValue << 4 | lowValue])
                }
                let actual = Data(hexEncoded: String(String.UnicodeScalarView([high, low])))
                if actual != nil {
                    decodedCount += 1
                }
                if actual != expected {
                    mismatches.append("U+\(String(high.value, radix: 16)) U+\(String(low.value, radix: 16))")
                }
            }
        }

        XCTAssertEqual(mismatches, [])
        XCTAssertEqual(decodedCount, 22 * 22)  // 22 hexadecimal digits: 0-9, a-f and A-F
    }

    // MARK: - Helper Methods

    /// The value of each hexadecimal digit, written out so the tests don't rely on the parser they check.
    private static let hexDigitValues: [Unicode.Scalar: UInt8] = {
        var values: [Unicode.Scalar: UInt8] = [:]
        for (value, digit) in "0123456789abcdef".unicodeScalars.enumerated() {
            values[digit] = UInt8(value)
        }
        for (value, digit) in "ABCDEF".unicodeScalars.enumerated() {
            values[digit] = UInt8(value + 10)
        }
        return values
    }()

    private func hex(_ data: Data, uppercase: Bool) -> String {
        data.map { String(format: uppercase ? "%02X" : "%02x", $0) }.joined()
    }
}
