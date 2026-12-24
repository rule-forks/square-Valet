import Foundation
import Keychain
import Keychain_Security

#if !os(tvOS) && !os(watchOS) && canImport(LocalAuthentication)
    import Keychain_Local_Authentication
#endif

struct Slice: Sendable {
    let service: Keychain.Service
    let access: Keychain.Access?
}

extension Slice {
    private static let canaryKey = "VAL_KeychainCanaryUsername"
    private static let canaryValue = "VAL_KeychainCanaryPassword"

    static func isCanary(_ key: String) -> Bool {
        key == canaryKey
    }

    func canAccess() -> Bool {
        if holdsCanary() { return true }
        try? item(Self.canaryKey).write(Self.canaryValue)
        return holdsCanary()
    }

    private func holdsCanary() -> Bool {
        (try? string(forKey: Self.canaryKey)) == Self.canaryValue
    }
}

extension Slice {
    private func item(_ key: String) -> Keychain.Item {
        Keychain.Item(service: service.name, account: key, scope: service.scope)
    }

    private func guarded(_ key: String, _ access: Keychain.Access) -> Keychain.Item.Guarded {
        guard case .protected(let group, _, _) = service.scope else {
            return Keychain.Item.Guarded(service: service.name, account: key, access: access)
        }
        return Keychain.Item.Guarded(service: service.name, account: key, group: group, access: access)
    }

    func contains(_ key: String) throws(KeychainError) -> Bool {
        guard !key.isEmpty else { throw .couldNotAccessKeychain }
        do {
            guard let access else { return try item(key).exists() }
            return try guarded(key, access).exists()
        } catch {
            throw KeychainError(status: error.status)
        }
    }

    func object(forKey key: String) throws(KeychainError) -> Data {
        guard !key.isEmpty else { throw .emptyKey }
        let bytes: [UInt8]?
        do { bytes = try item(key).bytes() } catch { throw KeychainError(reading: error) }
        guard let bytes else { throw .itemNotFound }
        return Data(bytes)
    }

    func string(forKey key: String) throws(KeychainError) -> String {
        try Self.string(try object(forKey: key))
    }

    private static func string(_ data: Data) throws(KeychainError) -> String {
        guard let string = String(data: data, encoding: .utf8) else { throw .itemNotFound }
        return string
    }

    func set(_ object: Data, forKey key: String) throws(KeychainError) {
        guard !key.isEmpty else { throw .emptyKey }
        if access != nil { try remove(key) }
        guard !object.isEmpty else { throw .emptyValue }
        #if os(macOS)
            if access == nil { try remove(key) }
        #endif
        do {
            if let access {
                try guarded(key, access).write([UInt8](object))
            } else {
                try item(key).write([UInt8](object))
            }
        } catch {
            throw KeychainError(status: error.status)
        }
    }

    func set(_ string: String, forKey key: String) throws(KeychainError) {
        try set(Data(string.utf8), forKey: key)
    }

    func remove(_ key: String) throws(KeychainError) {
        guard !key.isEmpty else { throw .emptyKey }
        do { try item(key).remove() } catch { try KeychainError.check(removing: error) }
    }

    func removeAll() throws(KeychainError) {
        do { try service.remove() } catch { try KeychainError.check(removing: error) }
    }

    func keys() throws(KeychainError) -> Set<String> {
        do { return Self.keys(try service.accounts()) } catch { throw KeychainError(status: error.status) }
    }

    private static func keys(_ accounts: [String]) -> Set<String> {
        Set(accounts.filter { !isCanary($0) })
    }
}

#if !os(tvOS) && !os(watchOS) && canImport(LocalAuthentication)
    extension Slice {
        func object(forKey key: String, with authentication: borrowing Keychain.Authentication) throws(KeychainError) -> Data {
            guard !key.isEmpty else { throw .emptyKey }
            guard let access else { return try object(forKey: key) }
            let bytes: [UInt8]?
            do { bytes = try guarded(key, access).bytes(with: authentication) } catch { throw KeychainError(reading: error) }
            guard let bytes else { throw .itemNotFound }
            return Data(bytes)
        }

        func string(forKey key: String, with authentication: borrowing Keychain.Authentication) throws(KeychainError) -> String {
            try Self.string(try object(forKey: key, with: authentication))
        }

        func object(forKey key: String, prompt: String) throws(KeychainError) -> Data {
            guard !prompt.isEmpty else { return try object(forKey: key) }
            return try object(forKey: key, with: Keychain.Authentication(reason: prompt))
        }

        func string(forKey key: String, prompt: String) throws(KeychainError) -> String {
            try Self.string(try object(forKey: key, prompt: prompt))
        }

        func keys(with authentication: borrowing Keychain.Authentication) throws(KeychainError) -> Set<String> {
            do { return Self.keys(try service.accounts(with: authentication)) } catch { throw KeychainError(status: error.status) }
        }
    }
#endif

extension KeychainError {
    fileprivate init(reading error: Keychain.Error) {
        self = error.status == errSecSuccess ? .itemNotFound : KeychainError(status: error.status)
    }

    fileprivate static func check(removing error: Keychain.Error) throws(KeychainError) {
        let error = KeychainError(status: error.status)
        guard error == .userCancelled else { throw error }
    }
}
