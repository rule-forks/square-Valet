//  Created by Dan Federman on 5/20/20.
//  Copyright © 2020 Square, Inc.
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
//  Changed in this fork: the import of Foundation is public.
//

public import Foundation

public struct MigratableKeyValuePair<Key: Hashable>: Hashable {

    public init(key: Key, value: Data) {
        self.key = key
        self.value = value
    }

    public init(key: Key, value: String) {
        self.key = key
        self.value = Data(value.utf8)
    }

    public let key: Key
    public let value: Data
}

@objc(VALMigratableKeyValuePairInput)
public final class ObjectiveCCompatibilityMigratableKeyValuePairInput: NSObject {

    init(key: Any, value: Data) {
        self.key = key
        self.value = value
    }

    @objc
    public let key: Any
    @objc
    public let value: Data
}

@objc(VALMigratableKeyValuePairOutput)
public class ObjectiveCCompatibilityMigratableKeyValuePairOutput: NSObject {

    @objc
    public init(key: String, value: Data) {
        self.key = key
        self.value = value
        preventMigration = false
    }

    @objc
    public init(key: String, stringValue: String) {
        self.key = key
        self.value = Data(stringValue.utf8)
        preventMigration = false
    }

    @available(swift, obsoleted: 1.0)
    @objc
    public static func preventMigration() -> ObjectiveCCompatibilityMigratableKeyValuePairOutput {
        ObjectiveCCompatibilityPreventMigrationOutput()
    }

    @objc
    public let key: String
    @objc
    public let value: Data

    fileprivate(set) var preventMigration: Bool

}

private final class ObjectiveCCompatibilityPreventMigrationOutput: ObjectiveCCompatibilityMigratableKeyValuePairOutput {

    init() {
        super.init(key: "", stringValue: "")
        preventMigration = true
    }

}
