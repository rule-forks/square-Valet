//  Created by Dan Federman and Eric Muller on 9/16/17.
//  Copyright © 2017 Square Inc.
//
//  Licensed under the Apache License Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//    http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing software
//  distributed under the License is distributed on an "AS IS" BASIS
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//
//  Changed in this fork: its layout, not what it does.
//

import Foundation

@objc(VALKeychainError)
public enum KeychainError: Int, CaseIterable, CustomStringConvertible, Swift.Error, Equatable, Sendable {
    case couldNotAccessKeychain
    case userCancelled
    case itemNotFound
    case missingEntitlement
    case emptyKey
    case emptyValue

    init(status: OSStatus) {
        switch status {
        case errSecItemNotFound:
            self = .itemNotFound

        case errSecUserCanceled,
            errSecAuthFailed:
            self = .userCancelled

        case errSecMissingEntitlement:
            self = .missingEntitlement

        default:
            self = .couldNotAccessKeychain
        }
    }

}

extension KeychainError {

    public var description: String {
        switch self {
        case .couldNotAccessKeychain: return "KeychainError.couldNotAccessKeychain"
        case .emptyKey: return "KeychainError.emptyKey"
        case .emptyValue: return "KeychainError.emptyValue"
        case .itemNotFound: return "KeychainError.itemNotFound"
        case .missingEntitlement: return "KeychainError.missingEntitlement"
        case .userCancelled: return "KeychainError.userCancelled"
        }
    }
}
