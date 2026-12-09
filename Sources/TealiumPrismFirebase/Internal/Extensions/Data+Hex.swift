//
//  Data+Hex.swift
//  TealiumPrismFirebase
//
//  Created by Sebastian Krajna on 25/11/2026.
//  Copyright © 2026 Tealium. All rights reserved.
//

import Foundation

extension Data {
    /// Creates data from a string of hexadecimal digits, two per byte, in upper or lower case.
    ///
    /// Returns `nil` if the string has an odd length or contains anything other than ASCII hexadecimal digits.
    init?(hexEncoded hex: String) {
        var data = Data(capacity: hex.utf8.count / 2)
        var start = hex.startIndex
        while start != hex.endIndex {
            guard let end = hex.index(start, offsetBy: 2, limitedBy: hex.endIndex) else {
                return nil
            }
            let pair = hex[start..<end]
            // `UInt8(_:radix:)` accepts a leading sign: "+f" would decode as 15.
            guard !pair.hasPrefix("+"), !pair.hasPrefix("-"),
                  let byte = UInt8(pair, radix: 16) else {
                return nil
            }
            data.append(byte)
            start = end
        }
        self = data
    }
}
