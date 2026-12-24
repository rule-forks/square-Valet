//  Created by Dan Federman and Eric Muller on 9/16/17.
//  Copyright © 2017 Square, Inc.
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//    http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//
//  Changed in this fork: it stands on rule.codes' keychain.
//

import Foundation
import Keychain

@objc(VALAccessibility)
public enum Accessibility: Int, CaseIterable, CustomStringConvertible, Equatable, Sendable {
    case whenUnlocked = 1
    case afterFirstUnlock = 2

    case whenPasscodeSetThisDeviceOnly = 4
    case whenUnlockedThisDeviceOnly = 5
    case afterFirstUnlockThisDeviceOnly = 6

}

extension Accessibility {
    var stored: Keychain.Accessibility {
        switch self {
        case .whenUnlocked: .unlocked
        case .afterFirstUnlock: .firstUnlock
        case .whenPasscodeSetThisDeviceOnly: .passcodeThisDevice
        case .whenUnlockedThisDeviceOnly: .unlockedThisDevice
        case .afterFirstUnlockThisDeviceOnly: .firstUnlockThisDevice
        }
    }
}

extension Accessibility {

    public var description: String {
        switch self {
        case .afterFirstUnlock:
            return "AccessibleAfterFirstUnlock"

        case .afterFirstUnlockThisDeviceOnly:
            return "AccessibleAfterFirstUnlockThisDeviceOnly"

        case .whenPasscodeSetThisDeviceOnly:
            return "AccessibleWhenPasscodeSetThisDeviceOnly"

        case .whenUnlocked:
            return "AccessibleWhenUnlocked"

        case .whenUnlockedThisDeviceOnly:
            return "AccessibleWhenUnlockedThisDeviceOnly"
        }
    }

    public var secAccessibilityAttribute: String {
        let accessibilityAttribute: CFString

        switch self {
        case .afterFirstUnlock:
            accessibilityAttribute = kSecAttrAccessibleAfterFirstUnlock

        case .afterFirstUnlockThisDeviceOnly:
            accessibilityAttribute = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

        case .whenPasscodeSetThisDeviceOnly:
            accessibilityAttribute = kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly

        case .whenUnlocked:
            accessibilityAttribute = kSecAttrAccessibleWhenUnlocked

        case .whenUnlockedThisDeviceOnly:
            accessibilityAttribute = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        }

        return accessibilityAttribute as String
    }
}
