//  Created by Dan Federman on 2/25/20.
//  Copyright © 2020 Square, Inc.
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

public struct SharedGroupIdentifier: CustomStringConvertible, Sendable {

    public init?(appIDPrefix: String, nonEmptyGroup groupIdentifier: String?) {
        guard !appIDPrefix.isEmpty, let groupIdentifier, !groupIdentifier.isEmpty else {
            return nil
        }

        self.prefix = appIDPrefix
        self.groupIdentifier = groupIdentifier
    }

    public init?(groupPrefix: String, nonEmptyGroup groupIdentifier: String?) {
        #if os(macOS)
            guard !groupPrefix.isEmpty, let groupIdentifier, !groupIdentifier.isEmpty else {
                return nil
            }
        #else
            guard groupPrefix == Self.appGroupPrefix, let groupIdentifier, !groupIdentifier.isEmpty else {
                return nil
            }
        #endif

        self.prefix = groupPrefix
        self.groupIdentifier = groupIdentifier
    }

    let prefix: String
    let groupIdentifier: String
}

extension SharedGroupIdentifier {

    public var description: String {
        prefix + "." + groupIdentifier
    }

    var asIdentifier: Identifier {
        guard let identifier = Identifier(nonEmpty: description) else { preconditionFailure("a prefix is never empty") }
        return identifier
    }

    private static let appGroupPrefix = "group"
}
