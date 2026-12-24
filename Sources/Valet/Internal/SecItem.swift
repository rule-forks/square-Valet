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

func execute<ReturnType>(in lock: NSLock, block: () throws -> ReturnType) rethrows -> ReturnType {
    lock.lock()
    defer {
        lock.unlock()
    }
    return try block()
}

final class SecItem {
}

extension SecItem {

    static func copy<DesiredType>(matching query: [String: AnyHashable]) throws(KeychainError) -> DesiredType {
        if query.isEmpty {
            assertionFailure("Must provide a query with at least one item")
        }

        var result: AnyObject? = nil
        let status = unsafe SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess else { throw KeychainError(status: status) }
        guard let result = result as? DesiredType else { throw KeychainError.itemNotFound }
        return result
    }

    static func deleteItems(matching query: [String: AnyHashable]) throws(KeychainError) {
        if query.isEmpty {
            assertionFailure("Must provide a query with at least one item")
        }

        var secItemQuery = query
        #if os(macOS)
            secItemQuery[kSecMatchLimit as String] = kSecMatchLimitAll
        #endif
        let status = SecItemDelete(secItemQuery as CFDictionary)

        guard status != errSecSuccess else { return }
        switch KeychainError(status: status) {
        case .couldNotAccessKeychain: throw .couldNotAccessKeychain
        case .missingEntitlement: throw .missingEntitlement
        case .emptyKey, .emptyValue, .itemNotFound, .userCancelled: break
        }
    }
}
