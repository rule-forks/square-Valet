# square-Valet

Building this package gives a work under the AGPL 3.0 (`LICENSE`) or under rule.codes' commercial licence, sold at https://rule.codes.

A fork of `square/Valet`. Not affiliated with `square`.

The API of Square's [Valet](https://github.com/square/Valet) 5.1.1, over rule.codes.

Code that is written against the original builds against this package when its manifest changes the lines below. The module is still `Valet`. An item that an app stored with the original is found by this package and the other way round: the names of the services, the access groups, the accessibility and the choice of keychain are the original's.

| The original's name | What gives it here |
|---|---|
| `Valet` | the original's class, which reads, writes, lists and removes with `Keychain.Item` and `Keychain.Service` of rule.codes' [keychain](https://github.com/rule-codes/keychain) |
| `SecureEnclaveValet` | the same over `Keychain.Item.Guarded`, an item that asks for its user |
| `SinglePromptSecureEnclaveValet` | the same with one `Keychain.Authentication` that its reads share |
| `migrateObjects…` | the original's code, because it takes a query of Apple's Security framework from its caller |

```swift
// The original
.package(url: "https://github.com/square/Valet", from: "5.1.1")
.product(name: "Valet", package: "Valet")

// This fork
.package(url: "https://github.com/rule-forks/square-Valet", branch: "main")
.product(name: "Valet", package: "square-Valet")
```

The manifest also declares at least version 27 for each of Apple's platforms it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name changes in every product the manifest takes from it. A target that takes the original by the name `"Valet"` alone also changes to `.product(…)` as above: SwiftPM accepts the short name only where the package has the product's name.

Where another dependency still takes the original, the root package also sets a mirror, with the original's URL exactly as that dependency writes it:

```sh
swift package config set-mirror --original https://github.com/square/Valet --mirror https://github.com/rule-forks/square-Valet
```

This works for a dependency that writes `.product(name: "Valet", package: "Valet")`. It does not work for one that writes `"Valet"` alone, because SwiftPM then finds no package of that name; that dependency must change its manifest first. Without a mirror SwiftPM refuses two packages with the same module.

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for macOS, iOS, tvOS, watchOS and visionOS 27, and like the original not for Linux. It is a Swift package only: the original's Xcode project, its Carthage build and its host apps for tests are left out.

## Tests

The original's tests are here unchanged, the Objective-C ones included. Valet keeps its items in the data protection keychain, which Apple opens only to a signed app with an entitlement. In a test process without one, such as `swift test`, the tests that need it either return at once, as the original wrote them, or fail, for the original as for this fork. `Tests/Adapter` holds this fork's own tests, some of which read and write the login keychain. `Tests/Header` lets the Objective-C tests find the module under SwiftPM.

In a signed app on macOS 27, on 24 December 2026, the original passed all 227 of its tests and this fork passed 218. The other 9 have no result for this fork: they ask for a password or a fingerprint, and their run was stopped before it was over. They are:

- in `SecureEnclaveIntegrationTests`: `test_secureEnclaveValetsWithEqualConfiguration_canAccessSameData`, `test_secureEnclaveValetsWithDifferingAccessControl_canNotAccessSameData`, `test_secureEnclaveSharedGroupValetsWithDifferingIdentifiers_canNotAccessSameData`;
- in `SinglePromptSecureEnclaveIntegrationTests`: `test_SinglePromptSecureEnclaveValetsWithEqualConfiguration_canAccessSameData`, `test_SinglePromptSecureEnclaveValetsWithDifferingAccessControl_canNotAccessSameData`, `test_SinglePromptSecureEnclaveValetsWithDifferingIdentifiers_canNotAccessSameData`, `test_allKeys`, `test_migrateObjectsFromValet_migratesSuccessfullyToSecureEnclave`, `test_migrateObjectsFromValet_migratesSuccessfullyAfterCanAccessKeychainCalls`.

No rule.codes package depends on this one.

## License

This package's own code is under AGPL 3.0 only, in `LICENSE`. rule.codes sells a commercial licence for it at https://rule.codes. The names, the tests and the code that comes from the original are Square's, under the Apache License 2.0 in `LICENSE-APACHE`. Each file that comes from the original keeps its header, and a changed one says that it was changed.
