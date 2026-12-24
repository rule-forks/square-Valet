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

typealias Keychain = Keychain::Keychain

extension Keychain {

    static func migrateObjects(matching query: [String: AnyHashable], into destination: Slice, compactMap: (MigratableKeyValuePair<AnyHashable>) throws -> MigratableKeyValuePair<String>?) throws {
        guard !query.isEmpty else {
            throw MigrationError.invalidQuery
        }

        guard query[kSecMatchLimit as String] as? String as CFString? != kSecMatchLimitOne else {
            throw MigrationError.invalidQuery
        }

        guard query[kSecReturnData as String] as? Bool != true else {
            throw MigrationError.invalidQuery
        }

        guard query[kSecReturnAttributes as String] as? Bool != false else {
            throw MigrationError.invalidQuery
        }

        guard query[kSecReturnRef as String] as? Bool != true else {
            throw MigrationError.invalidQuery
        }

        guard query[kSecReturnPersistentRef as String] as? Bool != false else {
            throw MigrationError.invalidQuery
        }

        guard query[kSecClass as String] as? String as CFString? == kSecClassGenericPassword else {
            throw MigrationError.invalidQuery
        }

        guard query[kSecAttrAccessControl as String] == nil else {
            throw MigrationError.invalidQuery
        }

        var secItemQuery = query
        secItemQuery[kSecMatchLimit as String] = kSecMatchLimitAll
        secItemQuery[kSecReturnAttributes as String] = true
        secItemQuery[kSecReturnData as String] = false
        secItemQuery[kSecReturnRef as String] = false
        secItemQuery[kSecReturnPersistentRef as String] = true

        let collection: Any = try SecItem.copy(matching: secItemQuery)
        let retrievedItemsToMigrate: [[String: AnyHashable]]
        if let singleMatch = collection as? [String: AnyHashable] {
            retrievedItemsToMigrate = [singleMatch]

        } else if let multipleMatches = collection as? [[String: AnyHashable]] {
            retrievedItemsToMigrate = multipleMatches

        } else {
            throw MigrationError.dataToMigrateInvalid
        }

        var retrievedItemsToMigrateWithData = [[String: AnyHashable]]()
        for retrievedItem in retrievedItemsToMigrate {
            guard let retrievedPersistentRef = retrievedItem[kSecValuePersistentRef as String] else {
                throw KeychainError.couldNotAccessKeychain

            }

            let retrieveDataQuery: [String: AnyHashable] = [
                kSecValuePersistentRef as String: retrievedPersistentRef,
                kSecReturnData as String: true,
            ]

            do {
                let data: Data = try SecItem.copy(matching: retrieveDataQuery)
                guard !data.isEmpty else {
                    throw MigrationError.dataToMigrateInvalid
                }

                var retrievedItemToMigrateWithData = retrievedItem
                retrievedItemToMigrateWithData[kSecValueData as String] = data
                retrievedItemsToMigrateWithData.append(retrievedItemToMigrateWithData)
            } catch KeychainError.itemNotFound {
                continue

            } catch {
                throw error
            }
        }

        var keyValuePairsToMigrate = [String: Data]()
        for keychainEntry in retrievedItemsToMigrateWithData {
            guard let key = keychainEntry[kSecAttrAccount as String] else {
                throw MigrationError.keyToMigrateInvalid
            }

            guard (key as? String).map(Slice.isCanary) != true else {
                continue
            }

            guard let data = keychainEntry[kSecValueData as String] as? Data else {
                throw MigrationError.dataToMigrateInvalid
            }

            guard let migratablePair = try compactMap(MigratableKeyValuePair<AnyHashable>(key: key, value: data)) else {
                continue
            }

            guard !migratablePair.key.isEmpty else {
                throw MigrationError.keyToMigrateInvalid
            }

            guard keyValuePairsToMigrate[migratablePair.key] == nil else {
                throw MigrationError.duplicateKeyToMigrate
            }

            guard !migratablePair.value.isEmpty else {
                throw MigrationError.dataToMigrateInvalid
            }

            guard (try? destination.contains(migratablePair.key)) == false else {
                throw MigrationError.keyToMigrateAlreadyExistsInValet
            }
            keyValuePairsToMigrate[migratablePair.key] = migratablePair.value
        }

        let keysInKeychainPreMigration = try destination.keys()

        for keyValuePair in keyValuePairsToMigrate {
            do {
                try destination.set(keyValuePair.value, forKey: keyValuePair.key)
            } catch {
                revertMigration(into: destination, keysInKeychainPreMigration: keysInKeychainPreMigration)
                throw error
            }
        }
    }

    static func migrateObjects(matching query: [String: AnyHashable], into destination: Slice, removeOnCompletion: Bool) throws {
        let keysInKeychainPreMigration = try destination.keys()

        try migrateObjects(matching: query, into: destination) { keychainKeyValuePair in
            guard let key = keychainKeyValuePair.key as? String else {
                throw MigrationError.keyToMigrateInvalid
            }
            return MigratableKeyValuePair(key: key, value: keychainKeyValuePair.value)
        }

        if removeOnCompletion {
            do {
                try SecItem.deleteItems(matching: query)
            } catch {
                revertMigration(into: destination, keysInKeychainPreMigration: keysInKeychainPreMigration)

                throw MigrationError.removalFailed
            }

        }
    }

    static func revertMigration(into destination: Slice, keysInKeychainPreMigration: Set<String>) {
        if let allKeysPostPotentiallyPartialMigration = try? destination.keys() {
            let migratedKeys = allKeysPostPotentiallyPartialMigration.subtracting(keysInKeychainPreMigration)
            migratedKeys.forEach { migratedKey in
                try? destination.remove(migratedKey)
            }
        }
    }

    static func revertMigration(into query: [String: AnyHashable], keysInKeychainPreMigration: Set<String>) {
        guard let destination = Slice(query: query) else { return }
        revertMigration(into: destination, keysInKeychainPreMigration: keysInKeychainPreMigration)
    }
}

extension Slice {
    fileprivate init?(query: [String: AnyHashable]) {
        guard let name = query[kSecAttrService as String] as? String else { return nil }
        let attribute = query[kSecAttrAccessible as String] as? String
        self.init(
            service: Keychain.Service(
                name: name,
                scope: .protected(
                    group: query[kSecAttrAccessGroup as String] as? String,
                    synchronized: query[kSecAttrSynchronizable as String] as? Bool == true,
                    accessibility: Accessibility.allCases.first { $0.secAccessibilityAttribute == attribute }?.stored
                )
            ),
            access: nil
        )
    }
}
