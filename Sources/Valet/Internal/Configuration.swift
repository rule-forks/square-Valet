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
//  Changed in this fork: its layout, not what it does.
//

import Foundation

enum Configuration: CustomStringConvertible, Sendable {
    case valet(Accessibility)
    case iCloud(CloudAccessibility)
    case secureEnclave(SecureEnclaveAccessControl)
    case singlePromptSecureEnclave(SecureEnclaveAccessControl)
}

extension Configuration {

    var description: String {
        switch self {
        case .valet:
            return "VALValet"

        case .iCloud:
            return "VALSynchronizableValet"

        case .secureEnclave:
            return "VALSecureEnclaveValet"

        case .singlePromptSecureEnclave:
            return "VALSinglePromptSecureEnclaveValet"
        }
    }

    var accessibility: Accessibility {
        switch self {
        case .valet(let accessibility):
            return accessibility

        case .iCloud(let cloudAccessibility):
            return cloudAccessibility.accessibility

        case .secureEnclave, .singlePromptSecureEnclave:
            return Accessibility.whenPasscodeSetThisDeviceOnly
        }
    }

    var prettyDescription: String {
        let configurationDescription: String = {
            switch self {
            case .valet:
                return "(Valet)"

            case .iCloud:
                return "(iCloud)"

            case .secureEnclave:
                return "(Secure Enclave)"

            case .singlePromptSecureEnclave:
                return "(Single Prompt)"
            }
        }()
        return "\(accessibility) \(configurationDescription)"
    }
}
