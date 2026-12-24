//  Created by Dan Federman on 9/19/17.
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

public final class SecureEnclave: Sendable {
}

extension SecureEnclave {

    static func canAccessKeychain(with service: Service) -> Bool {
        let noPromptValet: Valet
        switch service {
        case .standardOverride(let identifier, _):
            noPromptValet = .valet(with: identifier, accessibility: .whenPasscodeSetThisDeviceOnly)

        case .standard(let identifier, _):
            noPromptValet = .valet(with: identifier, accessibility: .whenPasscodeSetThisDeviceOnly)

        case .sharedGroupOverride(let identifier, _):
            noPromptValet = .sharedGroupValet(withExplicitlySet: identifier, accessibility: .whenPasscodeSetThisDeviceOnly)

        case .sharedGroup(let groupIdentifier, let identifier, _):
            noPromptValet = .sharedGroupValet(with: groupIdentifier, identifier: identifier, accessibility: .whenPasscodeSetThisDeviceOnly)
        }

        return noPromptValet.canAccessKeychain()
    }
}
