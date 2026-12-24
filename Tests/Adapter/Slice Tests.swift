#if canImport(Security)
    import Foundation
    import Keychain
    import Keychain_Security
    import Testing

    @testable import Valet

    @Suite struct `Slice Tests` {
        private static let identifier = Identifier(nonEmpty: "invented")!
        private static let group = SharedGroupIdentifier(appIDPrefix: "INVENTED", nonEmptyGroup: "group")!

        @Test(arguments: Accessibility.allCases)
        func `a Valet's slice names the part of the keychain that the original's query names`(accessibility: Accessibility) {
            let valets = [
                Valet.valet(with: Self.identifier, accessibility: accessibility),
                Valet.sharedGroupValet(with: Self.group, identifier: Self.identifier, accessibility: accessibility),
                Valet.valet(withExplicitlySet: Self.identifier, accessibility: accessibility),
                Valet.sharedGroupValet(withExplicitlySet: Self.group, accessibility: accessibility),
            ]
            for valet in valets {
                Self.expect(valet.service.slice, toMatch: valet.baseKeychainQuery)
            }
        }

        @Test(arguments: CloudAccessibility.allCases)
        func `an iCloud Valet's slice is synchronized`(accessibility: CloudAccessibility) {
            let valets = [
                Valet.iCloudValet(with: Self.identifier, accessibility: accessibility),
                Valet.iCloudSharedGroupValet(with: Self.group, accessibility: accessibility),
            ]
            for valet in valets {
                Self.expect(valet.service.slice, toMatch: valet.baseKeychainQuery)
            }
        }

        private static func expect(_ slice: Slice, toMatch query: [String: AnyHashable]) {
            guard case .protected(let group, let synchronized, let accessibility) = slice.service.scope else {
                Issue.record("the slice is not in the data protection keychain")
                return
            }
            #expect(query[kSecUseDataProtectionKeychain as String] as? Bool == true)
            #expect(query[kSecAttrService as String] as? String == slice.service.name)
            #expect(query[kSecAttrAccessGroup as String] as? String == group)
            #expect((query[kSecAttrSynchronizable as String] as? Bool ?? false) == synchronized)
            let attribute = query[kSecAttrAccessible as String] as? String
            #expect(Accessibility.allCases.first { $0.secAccessibilityAttribute == attribute }?.stored == accessibility)
            #expect(slice.access == nil)
        }

        @Test func `a Valet on the Secure Enclave asks for what its access control says`() {
            let slices = SecureEnclaveAccessControl.allValues().map { control in
                Service.sharedGroup(Self.group, nil, .secureEnclave(control)).slice
            }
            #expect(slices.map(\.access?.requirement) == [.presence, .passcode, .biometry(.enrolled), .biometry(.current)])
            #expect(slices.allSatisfy { $0.access?.accessibility == .passcodeThisDevice })
            #expect(slices.allSatisfy { $0.service.scope == .protected(group: Self.group.description) })
            #expect(Set(slices.map(\.service.name)).count == 4)
        }

        @Test func `an empty key or value is refused before the keychain is asked`() {
            let slice = Service.standard(Self.identifier, .valet(.whenUnlocked)).slice
            #expect(throws: KeychainError.emptyKey) { try slice.set("value", forKey: "") }
            #expect(throws: KeychainError.emptyValue) { try slice.set("", forKey: "key") }
            #expect(throws: KeychainError.emptyKey) { try slice.string(forKey: "") }
            #expect(throws: KeychainError.emptyKey) { try slice.remove("") }
            #expect(throws: KeychainError.couldNotAccessKeychain) { try slice.contains("") }
        }
    }
#endif

#if os(macOS)
    /// A test process has no entitlement for the data protection keychain, where every Valet keeps its items, so these
    /// tests put a slice on the login keychain instead.
    @Suite(.serialized) struct `Slice in the login keychain Tests` {
        private static func slice(_ name: String) throws -> Slice {
            let slice = Slice(service: .init(name: "codes.rule.valet.tests.\(name)"), access: nil)
            try slice.removeAll()
            return slice
        }

        @Test func `values are written, replaced, listed and removed`() throws {
            let slice = try Self.slice("values")
            defer { try? slice.removeAll() }
            #expect(throws: KeychainError.itemNotFound) { try slice.string(forKey: "a") }
            #expect(try !slice.contains("a"))
            try slice.set("first", forKey: "a")
            try slice.set("second", forKey: "a")
            try slice.set(Data([0xFF, 0xFE]), forKey: "b")
            #expect(try slice.contains("a"))
            #expect(try slice.string(forKey: "a") == "second")
            #expect(try slice.object(forKey: "b") == Data([0xFF, 0xFE]))
            #expect(throws: KeychainError.itemNotFound) { try slice.string(forKey: "b") }
            #expect(try slice.keys() == ["a", "b"])
            try slice.remove("a")
            try slice.remove("a")
            #expect(try slice.keys() == ["b"])
            try slice.removeAll()
            #expect(try slice.keys().isEmpty)
        }

        @Test func `the check for access leaves an item that no list shows`() throws {
            let slice = try Self.slice("canary")
            defer { try? slice.removeAll() }
            #expect(slice.canAccess())
            #expect(slice.canAccess())
            #expect(try slice.keys().isEmpty)
            #expect(try slice.service.accounts().count == 1)
        }

        @Test func `a write replaces the item, so nothing of the old one stays`() throws {
            let slice = try Self.slice("replaced")
            defer { try? slice.removeAll() }
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: slice.service.name,
                kSecAttrAccount as String: "a",
            ]
            let old = query.merging([kSecAttrComment as String: "left by another app", kSecValueData as String: Data("old".utf8)]) { $1 }
            #expect(SecItemAdd(old as CFDictionary, nil) == errSecSuccess)
            #expect(try Self.comment(query) == "left by another app")
            try slice.set("new", forKey: "a")
            #expect(try Self.comment(query) == nil)
            #expect(try slice.string(forKey: "a") == "new")
        }

        private static func comment(_ query: [String: Any]) throws -> String? {
            var found: CFTypeRef?
            let search = query.merging([kSecReturnAttributes as String: true]) { $1 }
            #expect(SecItemCopyMatching(search as CFDictionary, &found) == errSecSuccess)
            return try #require(found as? [String: Any])[kSecAttrComment as String] as? String
        }

        @Test func `a migration moves each value, and a clash moves none`() throws {
            let source = try Self.slice("source")
            let destination = try Self.slice("destination")
            defer {
                try? source.removeAll()
                try? destination.removeAll()
            }
            try source.set("1", forKey: "a")
            try source.set("2", forKey: "b")
            #expect(source.canAccess())
            let query: [String: AnyHashable] = [
                kSecClass as String: kSecClassGenericPassword as String,
                kSecAttrService as String: source.service.name,
            ]
            try destination.set("kept", forKey: "b")
            #expect(throws: MigrationError.keyToMigrateAlreadyExistsInValet) {
                try Keychain::Keychain.migrateObjects(matching: query, into: destination, removeOnCompletion: true)
            }
            #expect(try destination.keys() == ["b"])
            #expect(try source.keys() == ["a", "b"])
            try destination.remove("b")
            try Keychain::Keychain.migrateObjects(matching: query, into: destination, removeOnCompletion: true)
            #expect(try destination.string(forKey: "a") == "1")
            #expect(try destination.string(forKey: "b") == "2")
            #expect(try source.keys().isEmpty)
            Keychain::Keychain.revertMigration(into: destination, keysInKeychainPreMigration: ["a"])
            #expect(try destination.keys() == ["a"])
        }
    }
#endif
