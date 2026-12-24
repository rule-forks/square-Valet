//  Created by Dan Federman on 9/17/17.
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
//  Changed in this fork: its layout, not what it does.
//

import Foundation

@objc(VALCloudAccessibility)
public enum CloudAccessibility: Int, CaseIterable, CustomStringConvertible, Equatable, Sendable {
    case whenUnlocked = 1
    case afterFirstUnlock = 2

}

extension CloudAccessibility {

    public var description: String {
        accessibility.description
    }

    public var accessibility: Accessibility {
        switch self {
        case .whenUnlocked:
            return .whenUnlocked

        case .afterFirstUnlock:
            return .afterFirstUnlock
        }
    }

    public var secAccessibilityAttribute: String {
        accessibility.secAccessibilityAttribute
    }
}
