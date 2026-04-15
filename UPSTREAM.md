# Upstream Mapping

This file is the source of truth for how `swift-sexp`'s vendored sources relate
to their upstream origins. `CLAUDE.md` tells an agent how to use this file to
re-sync. Keep this file hand-edited — the agent updates only the **Last synced
commit** and **Last synced date** columns unless it is introducing a new
mapping (approved by the user).

## Upstream repositories

| Key          | URL                                                   | Default ref | Last synced commit                          | Last synced date |
|--------------|-------------------------------------------------------|-------------|---------------------------------------------|------------------|
| OpenSwiftUI  | https://github.com/OpenSwiftUIProject/OpenSwiftUI.git | main        | 3afd6642bb51500ea3edea03de744b1eb3942308    | 2025-03-24       |
| OpenGestures | https://github.com/OpenSwiftUIProject/OpenGestures.git| main        | _pending first sync_                        | _pending_        |

## File mappings

### Module: `SExpPrinter`

| Upstream                                                                          | Local                                                       | Adaptations |
|-----------------------------------------------------------------------------------|-------------------------------------------------------------|-------------|
| OpenSwiftUI:Sources/OpenSwiftUICore/Util/SExpPrinter.swift                        | Sources/SExpPrinter/SExpPrinter.swift                       | H, V        |
| OpenSwiftUI:Tests/OpenSwiftUICoreTests/Util/SExpPrinterTests.swift                | Tests/SExpPrinterTests/SExpPrinterTests.swift               | H, I        |

`Sources/SExpPrinter/SExpPrintable.swift` is hand-authored in this package; it
has no upstream counterpart.

### Module: `SwiftDescription`

| Upstream                                                                                  | Local                                                                                                                                                       | Adaptations         |
|-------------------------------------------------------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------|
| OpenSwiftUI:Sources/OpenSwiftUICore/Util/CustomRecursiveStringConvertible.swift           | Sources/SwiftDescription/CustomRecursiveStringConvertible.swift                                                                                             | H, V, T, C, X, F    |
| OpenSwiftUI:Sources/OpenSwiftUICore/Util/DefaultDescriptionAttribute.swift                | Sources/SwiftDescription/DefaultDescriptionAttribute.swift                                                                                                  | H, V, T             |
| OpenGestures:Sources/OpenGestures/Util/NestedCustomStringConvertible.swift                | Sources/SwiftDescription/NestedCustomStringConvertible.swift                                                                                                | H, V, S, M          |
| OpenSwiftUI:Tests/OpenSwiftUICoreTests/Util/CustomRecursiveStringConvertibleTests.swift   | Tests/SwiftDescriptionTests/CustomRecursiveStringConvertibleTests.swift **+** Tests/SwiftDescriptionTests/ColorResolvedNameTests.swift                      | H, I, T, N, C       |
| OpenGestures:Tests/OpenGesturesTests/Util/NestedCustomStringConvertibleTests.swift        | Tests/SwiftDescriptionTests/NestedCustomStringConvertibleTests.swift                                                                                        | H, I, S             |

## Adaptation codes

Each mapping row lists the transforms that were applied after copying the file.
Codes are closed: if a sync would require a new transform, stop and add it
here (with user approval) before applying it.

| Code | Rule |
|------|------|
| H    | Rewrite the file header block to `//  <Filename>\n//  <Local module>`. Drop `Audited for`, `Status:`, `ID:` lines. |
| V    | Promote every `package` visibility modifier on the public API surface to `public`. |
| I    | Replace upstream module imports (`OpenSwiftUICore`, `OpenGestures`, `OpenAttributeGraphShims`, `@_spi(...) import ...`) with plain `import <Local module>`. Keep `import Testing`. |
| S    | Remove `@_spi(Private)` attributes; affected members remain `public` via their enclosing extension. |
| T    | Strip `_TestApp.isIntending(...)` gating. Replacements: `DefaultDescriptionAttribute.all` → `Set(Self.allCases)`; `topLevelAttributes` body → `[]`; `topLevelAttributesWithoutIntent` test → assertion that `topLevelAttributes` is empty. |
| C    | `Color.Resolved.name` extension is gated. `#if OPENSWIFTUI` branch uses OpenSwiftUICore's `Color.Resolved`; `#elseif canImport(SwiftUI, _underlyingVersion: 7.0.0)` uses SwiftUI's `Color.ResolvedHDR` under `@available(iOS 26+, macOS 26+, tvOS 26+, watchOS 26+, visionOS 26+, *)`. The file-scope helper `colorNameForColorComponents` stays Foundation-only and is always compiled. |
| X    | Promote `fileprivate func escapeXML()` to `public func escapeXML()` on a public `String` extension so tests can exercise it without `@_private` imports. |
| F    | Top-level `import Foundation` becomes `public import Foundation` under `InternalImportsByDefault`, because `String` / `Double` / `Float` methods from Foundation leak through the public API. |
| N    | Replace `swift-numerics`'s `Double.isApproximatelyEqual(to:)` with a local `fileprivate` helper in the test file (absolute-diff with `1e-9` epsilon). Avoids adding a new package dep. |
| M    | `NestedCustomStringConvertible.populateNestedDescription` default impl: avoid the Swift 6.2 IR-gen crash triggered by `var value: Any` + reassignment inside a public protocol extension. Use `let` binding (`rawValue` + `value` pair) instead. Replace `value as? any Collection` with `Mirror(reflecting:).displayStyle` in `.collection / .set / .dictionary` plus `children.isEmpty` — same semantics, avoids the `any Collection` existential that also triggers the crash. |

## Known semantic differences vs. upstream

- `DefaultDescriptionAttribute.all` is no longer test-configurable; it always
  returns `Set(Self.allCases)`. Downstream callers that want filtering can
  override `defaultDescriptionAttributes` on their own types.
- `CustomRecursiveStringConvertible.topLevelAttributes` always returns `[]`.
  Upstream would inject a `statusBar` entry when `_TestApp` was intending to
  include it; that hook is gone.
- `NestedCustomStringConvertible.description` and `debugDescription` were
  `@_spi(Private) public` in OpenGestures. They are plain `public` here per
  user's explicit instruction.
- `NestedCustomStringConvertible.populateNestedDescription` default impl uses
  `Mirror.displayStyle` in place of `value as? any Collection` (adaptation M).
  For the standard collection types SwiftDescription cares about (Array, Set,
  Dictionary), `Mirror.displayStyle` reports `.collection` / `.set` /
  `.dictionary` and its `.children` reflects count, so the empty-check
  semantics match. Custom `Collection` conformances that don't expose their
  elements through `Mirror` would be treated as non-collections here — if that
  matters to a downstream user, drop the adaptation once the Swift 6.2 IR-gen
  crash is fixed.
