//  Created by Dan Federman on 9/18/17.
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

public import Foundation
import Keychain

@objc(VALSecureEnclaveValet)
public final class SecureEnclaveValet: NSObject, Sendable {

    @available(*, unavailable)
    override public init() {
        fatalError("Use the class methods above to create usable SecureEnclaveValet objects")
    }

    private convenience init(identifier: Identifier, accessControl: SecureEnclaveAccessControl) {
        self.init(
            identifier: identifier,
            service: .standard(identifier, .secureEnclave(accessControl)),
            accessControl: accessControl
        )
    }

    private convenience init(sharedAccess groupIdentifier: SharedGroupIdentifier, identifier: Identifier? = nil, accessControl: SecureEnclaveAccessControl) {
        self.init(
            identifier: identifier ?? groupIdentifier.asIdentifier,
            service: .sharedGroup(groupIdentifier, identifier, .secureEnclave(accessControl)),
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

    #if !os(tvOS) && !os(watchOS) && canImport(LocalAuthentication)
        public func object(forKey key: String, withPrompt userPrompt: String) throws(KeychainError) -> Data {
            lock.lock()
            defer {
                lock.unlock()
            }
            return try slice.object(forKey: key, prompt: userPrompt)
        }

        @available(swift, obsoleted: 1.0)
        @objc(objectForKey:withPrompt:error:)
        public func objc_object(forKey key: String, withPrompt userPrompt: String) throws -> Data {
            try object(forKey: key, withPrompt: userPrompt)
        }
    #else
        public func object(forKey key: String) throws(KeychainError) -> Data {
            lock.lock()
            defer {
                lock.unlock()
            }
            return try slice.object(forKey: key)
        }

        @available(swift, obsoleted: 1.0)
        @objc(objectForKey:error:)
        public func objc_object(forKey key: String) throws -> Data {
            try object(forKey: key)
        }
    #endif

    #if !os(tvOS) && canImport(LocalAuthentication)
        public func containsObject(forKey key: String) throws(KeychainError) -> Bool {
            lock.lock()
            defer {
                lock.unlock()
            }
            return try slice.contains(key)
        }
    #endif
    #if !os(tvOS) && !os(watchOS) && canImport(LocalAuthentication)
        public func string(forKey key: String, withPrompt userPrompt: String) throws(KeychainError) -> String {
            lock.lock()
            defer {
                lock.unlock()
            }
            return try slice.string(forKey: key, prompt: userPrompt)
        }

        @available(swift, obsoleted: 1.0)
        @objc(stringForKey:withPrompt:error:)
        public func objc_string(forKey key: String, withPrompt userPrompt: String) throws -> String {
            try string(forKey: key, withPrompt: userPrompt)
        }
    #else
        public func string(forKey key: String) throws(KeychainError) -> String {
            lock.lock()
            defer {
                lock.unlock()
            }
            return try slice.string(forKey: key)
        }

        @available(swift, obsoleted: 1.0)
        @objc(stringForKey:error:)
        public func objc_string(forKey key: String) throws -> String {
            try string(forKey: key)
        }
    #endif

    #if os(watchOS)
        @objc
        public func migrateObjectsFromSinglePromptSecureEnclaveValet(removeOnCompletion: Bool) throws {
            try execute(in: lock) {
                try Keychain.migrateObjects(
                    matching:
                        service
                        .asSinglePromptSecureEnclave(withAccessControl: accessControl)
                        .generateBaseQuery(),
                    into: slice,
                    removeOnCompletion: removeOnCompletion
                )
            }
        }
    #endif

    let service: Service

    private let lock = NSLock()

}

extension SecureEnclaveValet {

    @objc(valetWithIdentifier:accessControl:)
    public class func 🚫swift_valet(with identifier: String, accessControl: SecureEnclaveAccessControl) -> SecureEnclaveValet? {
        guard let identifier = Identifier(nonEmpty: identifier) else {
            return nil
        }
        return valet(with: identifier, accessControl: accessControl)
    }

    @objc(sharedGroupValetWithAppIDPrefix:sharedGroupIdentifier:accessControl:)
    public class func 🚫swift_sharedGroupValet(appIDPrefix: String, nonEmptyIdentifier identifier: String, accessControl: SecureEnclaveAccessControl) -> SecureEnclaveValet? {
        guard let identifier = SharedGroupIdentifier(appIDPrefix: appIDPrefix, nonEmptyGroup: identifier) else {
            return nil
        }
        return sharedGroupValet(with: identifier, accessControl: accessControl)
    }

    @objc(sharedGroupValetWithGroupPrefix:sharedGroupIdentifier:accessControl:)
    public class func 🚫swift_sharedGroupValet(groupPrefix: String, nonEmptyIdentifier identifier: String, accessControl: SecureEnclaveAccessControl) -> SecureEnclaveValet? {
        guard let identifier = SharedGroupIdentifier(groupPrefix: groupPrefix, nonEmptyGroup: identifier) else {
            return nil
        }
        return sharedGroupValet(with: identifier, accessControl: accessControl)
    }

    #if !os(tvOS) && canImport(LocalAuthentication)
        @available(swift, obsoleted: 1.0)
        @objc(containsObjectForKey:)
        public func 🚫swift_containsObject(forKey key: String) -> Bool {
            guard let containsObject = try? containsObject(forKey: key) else {
                return false
            }
            return containsObject
        }
    #endif

}

#if os(watchOS)
    extension Service {
        func asSinglePromptSecureEnclave(withAccessControl accessControl: SecureEnclaveAccessControl) -> Service {
            switch self {
            case .standard(let identifier, _):
                .standard(identifier, .singlePromptSecureEnclave(accessControl))

            case .sharedGroup(let sharedGroupIdentifier, let identifier, _):
                .sharedGroup(sharedGroupIdentifier, identifier, .singlePromptSecureEnclave(accessControl))

            case .standardOverride(let identifier, _):
                .standard(identifier, .singlePromptSecureEnclave(accessControl))

            case .sharedGroupOverride(let sharedGroupIdentifier, _):
                .sharedGroupOverride(service: sharedGroupIdentifier, .singlePromptSecureEnclave(accessControl))
            }
        }
    }
#endif

extension SecureEnclaveValet {

    public class func valet(with identifier: Identifier, accessControl: SecureEnclaveAccessControl) -> SecureEnclaveValet {
        let key = Service.standard(identifier, .secureEnclave(accessControl)).description
        if let existingValet = identifierToValetMap[key] { return existingValet }
        let valet = SecureEnclaveValet(identifier: identifier, accessControl: accessControl)
        identifierToValetMap[key] = valet
        return valet
    }

    public class func sharedGroupValet(with groupIdentifier: SharedGroupIdentifier, identifier: Identifier? = nil, accessControl: SecureEnclaveAccessControl) -> SecureEnclaveValet {
        let key = Service.sharedGroup(groupIdentifier, identifier, .secureEnclave(accessControl)).description
        if let existingValet = identifierToValetMap[key] { return existingValet }
        let valet = SecureEnclaveValet(sharedAccess: groupIdentifier, identifier: identifier, accessControl: accessControl)
        identifierToValetMap[key] = valet
        return valet
    }

    public static func == (lhs: SecureEnclaveValet, rhs: SecureEnclaveValet) -> Bool {
        lhs.service == rhs.service
    }

    private static let identifierToValetMap = WeakStorage<SecureEnclaveValet>()

    @objc
    public func canAccessKeychain() -> Bool {
        SecureEnclave.canAccessKeychain(with: service)
    }

    public func setObject(_ object: Data, forKey key: String) throws(KeychainError) {
        lock.lock()
        defer {
            lock.unlock()
        }
        return try slice.set(object, forKey: key)
    }

    @available(swift, obsoleted: 1.0)
    @objc(setObject:forKey:error:)
    public func objc_setObject(_ object: Data, forKey key: String) throws {
        try setObject(object, forKey: key)
    }

    public func setString(_ string: String, forKey key: String) throws(KeychainError) {
        lock.lock()
        defer {
            lock.unlock()
        }
        return try slice.set(string, forKey: key)
    }

    @available(swift, obsoleted: 1.0)
    @objc(setString:forKey:error:)
    public func objc_setString(_ string: String, forKey key: String) throws {
        try setString(string, forKey: key)
    }

    public func removeObject(forKey key: String) throws(KeychainError) {
        lock.lock()
        defer {
            lock.unlock()
        }
        return try slice.remove(key)
    }

    @available(swift, obsoleted: 1.0)
    @objc(removeObjectForKey:error:)
    public func objc_removeObject(forKey key: String) throws {
        try removeObject(forKey: key)
    }

    public func removeAllObjects() throws(KeychainError) {
        lock.lock()
        defer {
            lock.unlock()
        }
        return try slice.removeAll()
    }

    @available(swift, obsoleted: 1.0)
    @objc(removeAllObjectsAndReturnError:)
    public func objc_removeAllObjects() throws {
        try removeAllObjects()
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
