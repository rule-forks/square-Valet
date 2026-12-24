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

enum Service: CustomStringConvertible, Equatable, Sendable {
    case standard(Identifier, Configuration)
    case sharedGroup(SharedGroupIdentifier, Identifier?, Configuration)
    case standardOverride(service: Identifier, Configuration)
    case sharedGroupOverride(service: SharedGroupIdentifier, Configuration)
}

extension Service {

    static func == (lhs: Service, rhs: Service) -> Bool {
        lhs.description == rhs.description
    }

    var description: String {
        secService
    }

    static func standard(with configuration: Configuration, identifier: Identifier, accessibilityDescription: String) -> String {
        "VAL_\(configuration.description)_initWithIdentifier:accessibility:_\(identifier)_\(accessibilityDescription)"
    }

    static func sharedGroup(with configuration: Configuration, groupIdentifier: SharedGroupIdentifier, identifier: Identifier?, accessibilityDescription: String) -> String {
        guard let identifier else {
            return "VAL_\(configuration.description)_initWithSharedAccessGroupIdentifier:accessibility:_\(groupIdentifier.groupIdentifier)_\(accessibilityDescription)"
        }
        return "VAL_\(configuration.description)_initWithSharedAccessGroupIdentifier:accessibility:_\(groupIdentifier.groupIdentifier)_\(identifier)_\(accessibilityDescription)"
    }

    static func sharedGroup(with configuration: Configuration, explicitlySetIdentifier identifier: Identifier, accessibilityDescription: String) -> String {
        "VAL_\(configuration.description)_initWithSharedAccessGroupIdentifier:accessibility:_\(identifier)_\(accessibilityDescription)"
    }

    func generateBaseQuery() -> [String: AnyHashable] {
        var baseQuery: [String: AnyHashable] = [
            kSecClass as String: kSecClassGenericPassword as String,
            kSecAttrService as String: secService,
        ]

        baseQuery[kSecUseDataProtectionKeychain as String] = true

        let configuration: Configuration
        switch self {
        case .standard(_, let desiredConfiguration):
            configuration = desiredConfiguration

        case .sharedGroup(let groupIdentifier, _, let desiredConfiguration):
            baseQuery[kSecAttrAccessGroup as String] = groupIdentifier.description
            configuration = desiredConfiguration

        case .standardOverride(_, let desiredConfiguration):
            configuration = desiredConfiguration

        case .sharedGroupOverride(let identifier, let desiredConfiguration):
            baseQuery[kSecAttrAccessGroup as String] = identifier.description
            configuration = desiredConfiguration
        }

        switch configuration {
        case .valet:
            baseQuery[kSecAttrAccessible as String] = configuration.accessibility.secAccessibilityAttribute

        case .iCloud:
            baseQuery[kSecAttrSynchronizable as String] = true
            baseQuery[kSecAttrAccessible as String] = configuration.accessibility.secAccessibilityAttribute

        case .secureEnclave(let desiredAccessControl),
            .singlePromptSecureEnclave(let desiredAccessControl):
            baseQuery[kSecAttrAccessControl as String] = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, desiredAccessControl.secAccessControl, nil)
        }

        return baseQuery
    }

    var slice: Slice {
        let group: String?
        let configuration: Configuration
        switch self {
        case .standard(_, let desired), .standardOverride(_, let desired):
            (group, configuration) = (nil, desired)

        case .sharedGroup(let identifier, _, let desired), .sharedGroupOverride(let identifier, let desired):
            (group, configuration) = (identifier.description, desired)
        }

        switch configuration {
        case .valet(let accessibility):
            return Slice(
                service: Keychain.Service(name: secService, scope: .protected(group: group, accessibility: accessibility.stored)),
                access: nil
            )

        case .iCloud(let accessibility):
            return Slice(
                service: Keychain.Service(
                    name: secService,
                    scope: .protected(group: group, synchronized: true, accessibility: accessibility.accessibility.stored)
                ),
                access: nil
            )

        case .secureEnclave(let control), .singlePromptSecureEnclave(let control):
            return Slice(
                service: Keychain.Service(name: secService, scope: .protected(group: group)),
                access: Keychain.Access(control.requirement, accessibility: .passcodeThisDevice)
            )
        }
    }

    private var secService: String {
        var service: String
        switch self {
        case .standard(let identifier, let configuration):
            service = Service.standard(with: configuration, identifier: identifier, accessibilityDescription: configuration.accessibility.description)

        case .sharedGroup(let groupIdentifier, let identifier, let configuration):
            service = Service.sharedGroup(with: configuration, groupIdentifier: groupIdentifier, identifier: identifier, accessibilityDescription: configuration.accessibility.description)

        case .standardOverride(let identifier, _):
            service = identifier.description

        case .sharedGroupOverride(let identifier, _):
            service = identifier.groupIdentifier
        }

        switch self {
        case .standard(_, let configuration),
            .sharedGroup(_, _, let configuration):
            switch configuration {
            case .valet, .iCloud:
                break

            case .secureEnclave(let accessControl),
                .singlePromptSecureEnclave(let accessControl):
                service += accessControl.description
            }

            return service

        case .standardOverride,
            .sharedGroupOverride:
            return service
        }
    }
}
