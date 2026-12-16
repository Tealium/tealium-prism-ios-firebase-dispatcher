//
//  LogCategory+Firebase.swift
//  TealiumPrismFirebase
//
//  Created by Sebastian Krajna on 9/01/2026.
//  Copyright © 2026 Tealium. All rights reserved.
//

import TealiumPrismCore

/// Extension for TealiumPrismCore LogCategory to add Firebase category.
/// Matches the module id, as on Android.
extension LogCategory {
    static let firebaseDispatcher = FirebaseConstants.moduleType
}
