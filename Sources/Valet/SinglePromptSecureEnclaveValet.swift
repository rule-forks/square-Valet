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

#if !os(tvOS) && !os(watchOS) && canImport(LocalAuthentication)

    public import Foundation
    import Keychain
    import Keychain_Local_Authentication

    @objc(VALSinglePromptSecureEnclaveValet)
    public final class SinglePromptSecureEnclaveValet: NSObject, @unchecked Sendable {

        @available(*, unavailable)
        override public init() {
            fatalError("Use the class methods above to create usable SinglePromptSecureEnclaveValet objects")
        }

        private convenience init(identifier: Identifier, accessControl: SecureEnclaveAccessControl) {
            self.init(
                identifier: identifier,
                service: .standard(identifier, .singlePromptSecureEnclave(accessControl)),
                accessControl: accessControl
            )
        }

        private convenience init(sharedAccess groupIdentifier: SharedGroupIdentifier, identifier: Identifier? = nil, accessControl: SecureEnclaveAccessControl) {
            self.init(
                identifier: identifier ?? groupIdentifier.asIdentifier,
                service: .sharedGroup(groupIdentifier, identifier, .singlePromptSecureEnclave(accessControl)),
                accessControl: accessControl
            )
        }

        private init(identifier: Identifier, service: Service, accessControl: SecureEnclaveAccessControl) {
            self.identifier = identifier
            self.service = service
            self.accessControl = accessControl
        }

        override public var hash: Int {
            service.description.hashValue
        }

        public let identifier: Identifier
        @objc
        public let accessControl: SecureEnclaveAccessControl

        let service: Service

        private let lock = NSLock()
        private var authentication = Keychain.Authentication(reason: "")
    }

    extension SinglePromptSecureEnclaveValet {

        @objc(valetWithIdentifier:accessControl:)
        public class func 🚫swift_valet(with identifier: String, accessControl: SecureEnclaveAccessControl) -> SinglePromptSecureEnclaveValet? {
            guard let identifier = Identifier(nonEmpty: identifier) else {
                return nil
            }

            return valet(with: identifier, accessControl: accessControl)
        }

        @objc(sharedGroupValetWithAppIDPrefix:sharedGroupIdentifier:accessControl:)
        public class func 🚫swift_sharedGroupValet(appIDPrefix: String, nonEmptyIdentifier identifier: String, accessControl: SecureEnclaveAccessControl) -> SinglePromptSecureEnclaveValet? {
            guard let identifier = SharedGroupIdentifier(appIDPrefix: appIDPrefix, nonEmptyGroup: identifier) else {
                return nil
            }
            return sharedGroupValet(with: identifier, accessControl: accessControl)
        }

        @objc(sharedGroupValetWithGroupPrefix:sharedGroupIdentifier:accessControl:)
        public class func 🚫swift_sharedGroupValet(groupPrefix: String, nonEmptyIdentifier identifier: String, accessControl: SecureEnclaveAccessControl) -> SinglePromptSecureEnclaveValet? {
            guard let identifier = SharedGroupIdentifier(groupPrefix: groupPrefix, nonEmptyGroup: identifier) else {
                return nil
            }
            return sharedGroupValet(with: identifier, accessControl: accessControl)
        }

        @available(swift, obsoleted: 1.0)
        @objc(containsObjectForKey:)
        public func 🚫swift_containsObject(forKey key: String) -> Bool {
            guard let containsObject = try? containsObject(forKey: key) else {
                return false
            }
            return containsObject
        }

    }

    extension SinglePromptSecureEnclaveValet {

        public class func valet(with identifier: Identifier, accessControl: SecureEnclaveAccessControl) -> SinglePromptSecureEnclaveValet {
            let key = Service.standard(identifier, .singlePromptSecureEnclave(accessControl)).description
            if let existingValet = identifierToValetMap[key] { return existingValet }
            let valet = SinglePromptSecureEnclaveValet(identifier: identifier, accessControl: accessControl)
            identifierToValetMap[key] = valet
            return valet
        }

        public class func sharedGroupValet(with groupIdentifier: SharedGroupIdentifier, identifier: Identifier? = nil, accessControl: SecureEnclaveAccessControl) -> SinglePromptSecureEnclaveValet {
            let key = Service.sharedGroup(groupIdentifier, identifier, .singlePromptSecureEnclave(accessControl)).description
            if let existingValet = identifierToValetMap[key] { return existingValet }
            let valet = SinglePromptSecureEnclaveValet(sharedAccess: groupIdentifier, identifier: identifier, accessControl: accessControl)
            identifierToValetMap[key] = valet
            return valet
        }

        public static func == (lhs: SinglePromptSecureEnclaveValet, rhs: SinglePromptSecureEnclaveValet) -> Bool {
            lhs.service == rhs.service
        }

        private static let identifierToValetMap = WeakStorage<SinglePromptSecureEnclaveValet>()

        @objc
        public func canAccessKeychain() -> Bool {
            SecureEnclave.canAccessKeychain(with: service)
        }

        @objc
        public func setObject(_ object: Data, forKey key: String) throws {
            try execute(in: lock) {
                try slice.set(object, forKey: key)
            }
        }

        @objc
        public func object(forKey key: String, withPrompt userPrompt: String) throws -> Data {
            try execute(in: lock) {
                if !userPrompt.isEmpty { authentication.reason = userPrompt }
                return try slice.object(forKey: key, with: authentication)
            }
        }

        public func containsObject(forKey key: String) throws -> Bool {
            try execute(in: lock) {
                try slice.contains(key)
            }
        }

        @objc
        public func setString(_ string: String, forKey key: String) throws {
            try execute(in: lock) {
                try slice.set(string, forKey: key)
            }
        }

        @objc
        public func string(forKey key: String, withPrompt userPrompt: String) throws -> String {
            try execute(in: lock) {
                if !userPrompt.isEmpty { authentication.reason = userPrompt }
                return try slice.string(forKey: key, with: authentication)
            }
        }

        @objc
        public func requirePromptOnNextAccess() {
            execute(in: lock) {
                authentication = Keychain.Authentication(reason: "")
            }
        }

        @objc
        public func allKeys(userPrompt: String) throws -> Set<String> {
            try execute(in: lock) {
                guard userPrompt.isEmpty else {
                    return try slice.keys(with: Keychain.Authentication(reason: userPrompt))
                }
                return try slice.keys(with: authentication)
            }
        }

        @objc
        public func removeObject(forKey key: String) throws {
            try execute(in: lock) {
                try slice.remove(key)
            }
        }

        @objc
        public func removeAllObjects() throws {
            try execute(in: lock) {
                try slice.removeAll()
            }
        }

        @objc
        public func migrateObjects(matching query: [String: AnyHashable], removeOnCompletion: Bool) throws {
            try execute(in: lock) {
                try Keychain.migrateObjects(matching: query, into: slice, removeOnCompletion: removeOnCompletion)
            }
        }

        @objc
        public func migrateObjects(from valet: Valet, removeOnCompletion: Bool) throws {
            try migrateObjects(matching: valet.baseKeychainQuery, removeOnCompletion: removeOnCompletion)
        }

        private var slice: Slice {
            service.slice
        }
    }

#endif
