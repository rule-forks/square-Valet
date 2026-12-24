//  Created by Dan Federman and Eric Muller on 9/17/17.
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

@objc(VALValet)
public final class Valet: NSObject, Sendable {

    @available(*, unavailable)
    override public init() {
        fatalError("Use the class methods above to create usable Valet objects")
    }

    private convenience init(identifier: Identifier, configuration: Configuration) {
        self.init(
            identifier: identifier,
            service: .standard(identifier, configuration),
            configuration: configuration
        )
    }

    private convenience init(sharedAccess groupIdentifier: SharedGroupIdentifier, identifier: Identifier?, configuration: Configuration) {
        self.init(
            identifier: identifier ?? groupIdentifier.asIdentifier,
            service: .sharedGroup(groupIdentifier, identifier, configuration),
            configuration: configuration
        )
    }

    private init(identifier: Identifier, service: Service, configuration: Configuration) {
        self.identifier = identifier
        self.configuration = configuration
        self.service = service
        accessibility = configuration.accessibility
    }

    private init(overrideIdentifier: Identifier, configuration: Configuration) {
        self.identifier = overrideIdentifier
        self.configuration = configuration
        service = .standardOverride(service: identifier, configuration)
        accessibility = configuration.accessibility
    }

    private init(overrideSharedAccess identifier: SharedGroupIdentifier, configuration: Configuration) {
        self.identifier = identifier.asIdentifier
        self.configuration = configuration
        service = .sharedGroupOverride(service: identifier, configuration)
        accessibility = configuration.accessibility
    }

    override public var description: String {
        "\(super.description) \(identifier.description) \(configuration.prettyDescription)"
    }

    override public var hash: Int {
        service.description.hashValue
    }

    @objc
    public let accessibility: Accessibility
    public let identifier: Identifier

    #if os(macOS)
        @available(macOS 10.15, *)
        @objc
        public func migrateObjectsFromPreCatalina() throws {
            var keychainQuery = baseKeychainQuery
            keychainQuery[kSecUseDataProtectionKeychain as String] = false

            try migrateObjects(matching: keychainQuery, removeOnCompletion: false)
        }
    #endif

    let configuration: Configuration
    let service: Service

    private let lock = NSLock()
}

extension Valet {

    @available(swift, obsoleted: 1.0)
    @objc(valetWithIdentifier:accessibility:)
    public class func 🚫swift_vanillaValet(with identifier: String, accessibility: Accessibility) -> Valet? {
        guard let identifier = Identifier(nonEmpty: identifier) else {
            return nil
        }
        return valet(with: identifier, accessibility: accessibility)
    }

    @available(swift, obsoleted: 1.0)
    @objc(iCloudValetWithIdentifier:accessibility:)
    public class func 🚫swift_iCloudValet(with identifier: String, accessibility: CloudAccessibility) -> Valet? {
        guard let identifier = Identifier(nonEmpty: identifier) else {
            return nil
        }
        return iCloudValet(with: identifier, accessibility: accessibility)
    }

    @available(swift, obsoleted: 1.0)
    @objc(sharedGroupValetWithAppIDPrefix:sharedGroupIdentifier:accessibility:)
    public class func 🚫swift_vanillaSharedGroupValet(appIDPrefix: String, nonEmptyIdentifier identifier: String, accessibility: Accessibility) -> Valet? {
        guard let identifier = SharedGroupIdentifier(appIDPrefix: appIDPrefix, nonEmptyGroup: identifier) else {
            return nil
        }
        return sharedGroupValet(with: identifier, accessibility: accessibility)
    }

    @available(swift, obsoleted: 1.0)
    @objc(sharedGroupValetWithGroupPrefix:sharedGroupIdentifier:accessibility:)
    public class func 🚫swift_vanillaSharedGroupValet(groupPrefix: String, nonEmptyIdentifier identifier: String, accessibility: Accessibility) -> Valet? {
        guard let identifier = SharedGroupIdentifier(groupPrefix: groupPrefix, nonEmptyGroup: identifier) else {
            return nil
        }
        return sharedGroupValet(with: identifier, accessibility: accessibility)
    }

    @available(swift, obsoleted: 1.0)
    @objc(iCloudValetWithAppIDPrefix:sharedGroupIdentifier:accessibility:)
    public class func 🚫swift_iCloudSharedGroupValet(appIDPrefix: String, nonEmptyIdentifier identifier: String, accessibility: CloudAccessibility) -> Valet? {
        guard let identifier = SharedGroupIdentifier(appIDPrefix: appIDPrefix, nonEmptyGroup: identifier) else {
            return nil
        }
        return iCloudSharedGroupValet(with: identifier, accessibility: accessibility)
    }

    @available(swift, obsoleted: 1.0)
    @objc(iCloudValetWithGroupPrefix:sharedGroupIdentifier:accessibility:)
    public class func 🚫swift_iCloudSharedGroupValet(groupPrefix: String, nonEmptyIdentifier identifier: String, accessibility: CloudAccessibility) -> Valet? {
        guard let identifier = SharedGroupIdentifier(groupPrefix: groupPrefix, nonEmptyGroup: identifier) else {
            return nil
        }
        return iCloudSharedGroupValet(with: identifier, accessibility: accessibility)
    }

    @available(swift, obsoleted: 1.0)
    @objc(valetWithExplicitlySetIdentifier:accessibility:)
    public class func 🚫swift_valet(withExplicitlySet identifier: String, accessibility: Accessibility) -> Valet? {
        guard let identifier = Identifier(nonEmpty: identifier) else {
            return nil
        }
        return findOrCreate(explicitlySet: identifier, configuration: .valet(accessibility))
    }

    @available(swift, obsoleted: 1.0)
    @objc(iCloudValetWithExplicitlySetIdentifier:accessibility:)
    public class func 🚫swift_iCloudValet(withExplicitlySet identifier: String, accessibility: CloudAccessibility) -> Valet? {
        guard let identifier = Identifier(nonEmpty: identifier) else {
            return nil
        }
        return findOrCreate(explicitlySet: identifier, configuration: .iCloud(accessibility))
    }

    @available(swift, obsoleted: 1.0)
    @objc(valetWithAppIDPrefix:explicitlySetSharedGroupIdentifier:accessibility:)
    public class func 🚫swift_sharedGroupValet(appIDPrefix: String, withExplicitlySet identifier: String, accessibility: Accessibility) -> Valet? {
        guard let identifier = SharedGroupIdentifier(appIDPrefix: appIDPrefix, nonEmptyGroup: identifier) else {
            return nil
        }
        return findOrCreate(explicitlySet: identifier, configuration: .valet(accessibility))
    }

    @available(swift, obsoleted: 1.0)
    @objc(iCloudValetWithAppIDPrefix:explicitlySetSharedGroupIdentifier:accessibility:)
    public class func 🚫swift_iCloudSharedGroupValet(appIDPrefix: String, withExplicitlySet identifier: String, accessibility: CloudAccessibility) -> Valet? {
        guard let identifier = SharedGroupIdentifier(appIDPrefix: appIDPrefix, nonEmptyGroup: identifier) else {
            return nil
        }
        return findOrCreate(explicitlySet: identifier, configuration: .iCloud(accessibility))
    }

    @available(swift, obsoleted: 1.0)
    @objc(containsObjectForKey:)
    public func 🚫swift_containsObject(forKey key: String) -> Bool {
        guard let containsObject = try? containsObject(forKey: key) else {
            return false
        }
        return containsObject
    }

    @available(swift, obsoleted: 1.0)
    @objc(migrateObjectsMatching:compactMap:error:)
    public func 🚫swift_migrateObjects(
        matching query: [String: AnyHashable],
        compactMap: (ObjectiveCCompatibilityMigratableKeyValuePairInput) -> ObjectiveCCompatibilityMigratableKeyValuePairOutput?
    ) throws {
        try objc_compatibility_migrateObjects(matching: query, compactMap: compactMap)
    }

    @available(swift, obsoleted: 1.0)
    @objc(migrateObjectsFrom:compactMap:error:)
    public func 🚫swift_migrateObjects(from valet: Valet, compactMap: (ObjectiveCCompatibilityMigratableKeyValuePairInput) -> ObjectiveCCompatibilityMigratableKeyValuePairOutput?) throws {
        try objc_compatibility_migrateObjects(matching: valet.baseKeychainQuery, compactMap: compactMap)
    }

    private func objc_compatibility_migrateObjects(
        matching query: [String: AnyHashable],
        compactMap: (ObjectiveCCompatibilityMigratableKeyValuePairInput) -> ObjectiveCCompatibilityMigratableKeyValuePairOutput?
    ) throws {
        try execute(in: lock) {
            struct PreventedMigrationSentinel: Swift.Error {}
            do {
                try Keychain.migrateObjects(matching: query, into: slice) { input in
                    guard let output = compactMap(ObjectiveCCompatibilityMigratableKeyValuePairInput(key: input.key, value: input.value)) else {
                        return nil
                    }
                    guard !output.preventMigration else {
                        throw PreventedMigrationSentinel()
                    }
                    return MigratableKeyValuePair<String>(key: output.key, value: output.value)
                }
            } catch is PreventedMigrationSentinel {
            } catch {
                throw error
            }
        }
    }

}

extension Valet {

    class func permutations(with identifier: Identifier) -> [Valet] {
        Accessibility.allCases.map { accessibility in
            .valet(with: identifier, accessibility: accessibility)
        }
    }

    class func permutations(with groupIdentifier: SharedGroupIdentifier, identifier: Identifier? = nil) -> [Valet] {
        Accessibility.allCases.map { accessibility in
            .sharedGroupValet(with: groupIdentifier, identifier: identifier, accessibility: accessibility)
        }
    }

    class func iCloudPermutations(with identifier: Identifier) -> [Valet] {
        CloudAccessibility.allCases.map { cloudAccessibility in
            .iCloudValet(with: identifier, accessibility: cloudAccessibility)
        }
    }

    class func iCloudPermutations(with identifier: SharedGroupIdentifier) -> [Valet] {
        CloudAccessibility.allCases.map { cloudAccessibility in
            .iCloudSharedGroupValet(with: identifier, accessibility: cloudAccessibility)
        }
    }

    class func permutations(withExplictlySet identifier: Identifier, shared: Bool = false) -> [Valet] {
        Accessibility.allCases.map { accessibility in
            .valet(withExplicitlySet: identifier, accessibility: accessibility)
        }
    }

    class func permutations(withExplictlySet identifier: SharedGroupIdentifier) -> [Valet] {
        Accessibility.allCases.map { accessibility in
            .sharedGroupValet(withExplicitlySet: identifier, accessibility: accessibility)
        }
    }

    class func iCloudPermutations(withExplictlySet identifier: Identifier, shared: Bool = false) -> [Valet] {
        CloudAccessibility.allCases.map { cloudAccessibility in
            .iCloudValet(withExplicitlySet: identifier, accessibility: cloudAccessibility)
        }
    }

    class func iCloudPermutations(withExplictlySet identifier: SharedGroupIdentifier) -> [Valet] {
        CloudAccessibility.allCases.map { cloudAccessibility in
            .iCloudSharedGroupValet(withExplicitlySet: identifier, accessibility: cloudAccessibility)
        }
    }

}

extension Valet {

    public class func valet(with identifier: Identifier, accessibility: Accessibility) -> Valet {
        findOrCreate(identifier, configuration: .valet(accessibility))
    }

    public class func iCloudValet(with identifier: Identifier, accessibility: CloudAccessibility) -> Valet {
        findOrCreate(identifier, configuration: .iCloud(accessibility))
    }

    public class func sharedGroupValet(
        with groupIdentifier: SharedGroupIdentifier,
        identifier: Identifier? = nil,
        accessibility: Accessibility
    ) -> Valet {
        findOrCreate(groupIdentifier, identifier: identifier, configuration: .valet(accessibility))
    }

    public class func iCloudSharedGroupValet(with groupIdentifier: SharedGroupIdentifier, identifier: Identifier? = nil, accessibility: CloudAccessibility) -> Valet {
        findOrCreate(groupIdentifier, identifier: identifier, configuration: .iCloud(accessibility))
    }

    public class func valet(withExplicitlySet identifier: Identifier, accessibility: Accessibility) -> Valet {
        findOrCreate(explicitlySet: identifier, configuration: .valet(accessibility))
    }

    public class func iCloudValet(withExplicitlySet identifier: Identifier, accessibility: CloudAccessibility) -> Valet {
        findOrCreate(explicitlySet: identifier, configuration: .iCloud(accessibility))
    }

    public class func sharedGroupValet(withExplicitlySet identifier: SharedGroupIdentifier, accessibility: Accessibility) -> Valet {
        findOrCreate(explicitlySet: identifier, configuration: .valet(accessibility))
    }

    public class func iCloudSharedGroupValet(withExplicitlySet identifier: SharedGroupIdentifier, accessibility: CloudAccessibility) -> Valet {
        findOrCreate(explicitlySet: identifier, configuration: .iCloud(accessibility))
    }

    public static func == (lhs: Valet, rhs: Valet) -> Bool {
        lhs.service == rhs.service
    }

    private static let identifierToValetMap = WeakStorage<Valet>()

    private class func findOrCreate(_ identifier: Identifier, configuration: Configuration) -> Valet {
        let service: Service = .standard(identifier, configuration)
        let key = service.description
        if let existingValet = identifierToValetMap[key] { return existingValet }
        let valet = Valet(identifier: identifier, configuration: configuration)
        identifierToValetMap[key] = valet
        return valet
    }

    private class func findOrCreate(_ groupIdentifier: SharedGroupIdentifier, identifier: Identifier?, configuration: Configuration) -> Valet {
        let service: Service = .sharedGroup(groupIdentifier, identifier, configuration)
        let key = service.description
        if let existingValet = identifierToValetMap[key] { return existingValet }
        let valet = Valet(sharedAccess: groupIdentifier, identifier: identifier, configuration: configuration)
        identifierToValetMap[key] = valet
        return valet
    }

    private class func findOrCreate(explicitlySet identifier: Identifier, configuration: Configuration) -> Valet {
        let service: Service = .standardOverride(service: identifier, configuration)
        let key = service.description + configuration.description + configuration.accessibility.description + identifier.description
        if let existingValet = identifierToValetMap[key] { return existingValet }
        let valet = Valet(overrideIdentifier: identifier, configuration: configuration)
        identifierToValetMap[key] = valet
        return valet
    }

    private class func findOrCreate(explicitlySet identifier: SharedGroupIdentifier, configuration: Configuration) -> Valet {
        let service: Service = .sharedGroupOverride(service: identifier, configuration)
        let key = service.description + configuration.description + configuration.accessibility.description + identifier.description
        if let existingValet = identifierToValetMap[key] { return existingValet }
        let valet = Valet(overrideSharedAccess: identifier, configuration: configuration)
        identifierToValetMap[key] = valet
        return valet
    }

    @objc
    public func canAccessKeychain() -> Bool {
        execute(in: lock) {
            return slice.canAccess()
        }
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

    public func containsObject(forKey key: String) throws(KeychainError) -> Bool {
        lock.lock()
        defer {
            lock.unlock()
        }
        return try slice.contains(key)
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

    public func string(forKey key: String) throws(KeychainError) -> String {
        lock.lock()
        defer {
            lock.unlock()
        }
        return try slice.string(forKey: key)
    }

    @objc(stringForKey:error:)
    public func objc_string(forKey key: String) throws -> String {
        try string(forKey: key)
    }

    public func allKeys() throws(KeychainError) -> Set<String> {
        lock.lock()
        defer {
            lock.unlock()
        }
        return try slice.keys()
    }

    @available(swift, obsoleted: 1.0)
    @objc(allKeysWithError:)
    public func objc_allKeys() throws -> Set<String> {
        try allKeys()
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

    public func migrateObjects(matching query: [String: AnyHashable], compactMap: (MigratableKeyValuePair<AnyHashable>) throws -> MigratableKeyValuePair<String>?) throws {
        try execute(in: lock) {
            try Keychain.migrateObjects(matching: query, into: slice, compactMap: compactMap)
        }
    }

    @objc
    public func migrateObjects(matching query: [String: AnyHashable], removeOnCompletion: Bool) throws {
        try execute(in: lock) {
            try Keychain.migrateObjects(matching: query, into: slice, removeOnCompletion: removeOnCompletion)
        }
    }

    public func migrateObjects(from valet: Valet, compactMap: (MigratableKeyValuePair<AnyHashable>) throws -> MigratableKeyValuePair<String>?) throws {
        try execute(in: lock) {
            try Keychain.migrateObjects(matching: valet.baseKeychainQuery, into: slice, compactMap: compactMap)
        }
    }

    @objc
    public func migrateObjects(from valet: Valet, removeOnCompletion: Bool) throws {
        try migrateObjects(matching: valet.baseKeychainQuery, removeOnCompletion: removeOnCompletion)
    }

    @objc
    public func migrateObjectsFromAlwaysAccessibleValet(removeOnCompletion: Bool) throws {
        var keychainQuery = baseKeychainQuery

        #if os(macOS)
            keychainQuery[kSecUseDataProtectionKeychain as String] = nil
        #endif

        keychainQuery[kSecAttrAccessible as String] = "dk"
        let accessibilityDescription = "AccessibleAlways"
        let serviceAttribute: String
        switch service {
        case .sharedGroup(let sharedGroupIdentifier, let identifier, _):
            serviceAttribute = Service.sharedGroup(with: configuration, groupIdentifier: sharedGroupIdentifier, identifier: identifier, accessibilityDescription: accessibilityDescription)

        case .standard:
            serviceAttribute = Service.standard(with: configuration, identifier: identifier, accessibilityDescription: accessibilityDescription)

        case .sharedGroupOverride(let sharedGroupIdentifier, _):
            serviceAttribute = sharedGroupIdentifier.description

        case .standardOverride:
            serviceAttribute = identifier.description
        }
        keychainQuery[kSecAttrService as String] = serviceAttribute
        try migrateObjects(matching: keychainQuery, removeOnCompletion: removeOnCompletion)
    }

    @objc
    public func migrateObjectsFromAlwaysAccessibleThisDeviceOnlyValet(removeOnCompletion: Bool) throws {
        var keychainQuery = baseKeychainQuery

        #if os(macOS)
            keychainQuery[kSecUseDataProtectionKeychain as String] = nil
        #endif

        keychainQuery[kSecAttrAccessible as String] = "dku"
        let accessibilityDescription = "AccessibleAlwaysThisDeviceOnly"
        let serviceAttribute: String
        switch service {
        case .sharedGroup(let groupIdentifier, let identifier, _):
            serviceAttribute = Service.sharedGroup(with: configuration, groupIdentifier: groupIdentifier, identifier: identifier, accessibilityDescription: accessibilityDescription)

        case .standard:
            serviceAttribute = Service.standard(with: configuration, identifier: identifier, accessibilityDescription: accessibilityDescription)

        case .sharedGroupOverride:
            serviceAttribute = Service.sharedGroup(with: configuration, explicitlySetIdentifier: identifier, accessibilityDescription: accessibilityDescription)

        case .standardOverride:
            serviceAttribute = Service.standard(with: configuration, identifier: identifier, accessibilityDescription: accessibilityDescription)
        }
        keychainQuery[kSecAttrService as String] = serviceAttribute
        try migrateObjects(matching: keychainQuery, removeOnCompletion: removeOnCompletion)
    }
    var baseKeychainQuery: [String: AnyHashable] {
        service.generateBaseQuery()
    }

    private var slice: Slice {
        service.slice
    }
}
