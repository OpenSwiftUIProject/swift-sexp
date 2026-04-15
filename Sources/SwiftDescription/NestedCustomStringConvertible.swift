//
//  NestedCustomStringConvertible.swift
//  SwiftDescription

// MARK: - NestedCustomStringConvertible

/// A type that publishes a brace-indented nested description.
///
/// Conforming types produce a hierarchical description where the outermost
/// value is wrapped in `TypeName { ... }` and each labeled child appears
/// on its own indented line. The default implementation uses `Mirror` to
/// reflect the type's stored properties, skipping `nil` optionals and
/// empty collections automatically.
///
/// ```swift
/// struct Node: NestedCustomStringConvertible {
///     var id: Int
///     var children: [Node] = []
/// }
///
/// print(Node(id: 1, children: [Node(id: 2)]))
/// // Node {
/// //   id: 1
/// //   children: Array<Node> {
/// //     Node {
/// //       id: 2
/// //     }
/// //   }
/// // }
/// ```
public protocol NestedCustomStringConvertible: CustomDebugStringConvertible, CustomStringConvertible {
    /// Populates `nested` with labeled children for this value.
    ///
    /// Override to customize which properties appear, to set a
    /// ``NestedDescription/customPrefix`` / ``NestedDescription/customSuffix``,
    /// or to render leaf values with no braces.
    ///
    /// - Parameter nested: A ``NestedDescription`` to fill with children.
    func populateNestedDescription(_ nested: inout NestedDescription)
}

extension NestedCustomStringConvertible {
    /// Default: walks the type's `Mirror` and appends every labeled child,
    /// unwrapping optionals and skipping empty collections (arrays, sets,
    /// dictionaries).
    public func populateNestedDescription(_ nested: inout NestedDescription) {
        let mirror = Mirror(reflecting: self)
        for child in mirror.children {
            guard let label = child.label else { continue }
            let rawValue = child.value
            let value: Any
            if let optional = rawValue as? OptionalProtocol {
                guard !optional.isNil, let unwrapped = optional.value else { continue }
                value = unwrapped
            } else {
                value = rawValue
            }
            let valueMirror = Mirror(reflecting: value)
            switch valueMirror.displayStyle {
            case .collection?, .set?, .dictionary?:
                guard !valueMirror.children.isEmpty else { continue }
            default:
                break
            }
            nested.append(value, label: label)
        }
    }

    /// The rendered nested description for this value.
    public var description: String {
        var nested = NestedDescription(depth: 0, target: self)
        populateNestedDescription(&nested)
        return nested.description
    }

    /// Same as ``description`` — included so `print(debugPrint: ...)` and
    /// `dump(...)` produce the same output as `print`.
    public var debugDescription: String {
        description
    }
}

// MARK: - OptionalProtocol

/// A type-erased witness for `Optional<Wrapped>`.
///
/// Used internally by the default ``NestedCustomStringConvertible/populateNestedDescription(_:)``
/// implementation to detect and unwrap `Optional` values reflected through
/// `Mirror` without knowing the concrete `Wrapped` type statically. Public
/// so that generic code in downstream modules can reuse it for similar
/// type-erased optional handling.
public protocol OptionalProtocol {
    /// `true` when the underlying optional is `.none`.
    var isNil: Bool { get }

    /// The wrapped value, or `nil` when the underlying optional is `.none`.
    var value: Any? { get }
}

extension Optional: OptionalProtocol {
    public var isNil: Bool {
        switch self {
        case .none: true
        case .some: false
        }
    }

    public var value: Any? {
        switch self {
        case .none: nil
        case let .some(value): value
        }
    }
}

// MARK: - Standard Library Conformances

extension Array: NestedCustomStringConvertible where Element: NestedCustomStringConvertible {
    public func populateNestedDescription(_ nested: inout NestedDescription) {
        for element in self {
            var child = NestedDescription(depth: nested.depth + 1, target: element)
            element.populateNestedDescription(&child)
            nested.append(child.description)
        }
    }
}

extension Set: NestedCustomStringConvertible where Element: NestedCustomStringConvertible {
    public func populateNestedDescription(_ nested: inout NestedDescription) {
        for element in self {
            var child = NestedDescription(depth: nested.depth + 1, target: element)
            element.populateNestedDescription(&child)
            nested.append(child.description)
        }
    }
}

extension Dictionary: NestedCustomStringConvertible where Value: NestedCustomStringConvertible {
    public func populateNestedDescription(_ nested: inout NestedDescription) {
        for (key, value) in self {
            var child = NestedDescription(depth: nested.depth + 1, target: value)
            value.populateNestedDescription(&child)
            nested.append(child.description, label: String(describing: key))
        }
    }
}

// MARK: - NestedDescription

/// Accumulates labeled children and renders them as a brace-delimited,
/// indentation-aware description.
///
/// The description is assembled in three phases:
/// 1. ``buildOpening()`` emits the header: `customPrefix` if set,
///    otherwise `TypeName`, an optional class address and `Identifiable`
///    id, and an opening `{`.
/// 2. ``buildBody()`` joins the ``buffer`` lines with newlines and the
///    appropriate indent.
/// 3. ``buildClosing()`` emits `customSuffix ?? "}"`, preceded by a
///    newline and indent when there is a body.
///
/// Most users don't construct one directly — ``NestedCustomStringConvertible/populateNestedDescription(_:)``
/// receives an `inout NestedDescription` to fill in.
public struct NestedDescription {
    /// Layout and identity toggles for a ``NestedDescription``.
    public struct Options: OptionSet, Sendable {
        public let rawValue: Int

        public init(rawValue: Int) {
            self.rawValue = rawValue
        }

        /// Suppress the leading `TypeName` in the opening line.
        public static let hideTypeName = Self(rawValue: 1 << 0)

        /// Suppress the `Identifiable.id` in the opening line.
        public static let hideIdentity = Self(rawValue: 1 << 1)

        /// Suppress the class-instance address in the opening line for
        /// reference types.
        public static let hideClassAddress = Self(rawValue: 1 << 2)

        /// Render children comma-separated on a single line rather than
        /// indented on separate lines.
        public static let compact = Self(rawValue: 1 << 3)
    }

    /// Layout and identity toggles.
    public var options: Options

    /// When non-`nil`, replaces the computed opening header entirely.
    public var customPrefix: String?

    /// When non-`nil`, replaces the default closing `}`.
    public var customSuffix: String?

    /// Nesting depth; controls indentation of each body line.
    public let depth: Int

    /// The value being described. Read by ``buildOpening()`` to derive
    /// type name, class identity, and `Identifiable.id`.
    public let target: Any

    /// Accumulated child lines. Normally populated via ``append(_:label:)``.
    public var buffer: [String]

    /// Creates a new description for a given `target` at a given `depth`.
    ///
    /// - Parameters:
    ///   - options: Layout toggles. Defaults to `[]`.
    ///   - customPrefix: Optional replacement for the computed opening.
    ///   - customSuffix: Optional replacement for the default closing `}`.
    ///   - depth: Nesting depth; 0 for the root.
    ///   - target: The value being described.
    ///   - buffer: Initial buffer contents; defaults to empty.
    public init(
        options: Options = [],
        customPrefix: String? = nil,
        customSuffix: String? = nil,
        depth: Int,
        target: Any,
        buffer: [String] = []
    ) {
        self.options = options
        self.customPrefix = customPrefix
        self.customSuffix = customSuffix
        self.depth = depth
        self.target = target
        self.buffer = buffer
    }

    /// Appends a child value to the buffer.
    ///
    /// `nil` content is skipped. Content that conforms to
    /// ``NestedCustomStringConvertible`` is rendered recursively; other
    /// content is rendered via string interpolation.
    ///
    /// - Parameters:
    ///   - content: The value to render, or `nil` to skip.
    ///   - label: Optional label prepended as `"label: "`.
    mutating public func append<T>(
        _ content: T?,
        label: String? = nil
    ) {
        guard let content else {
            return
        }
        var result: String = ""
        if let label {
            result += "\(label): "
        }
        if let nestedConvertible = content as? any NestedCustomStringConvertible {
            var childNested = NestedDescription(depth: depth + 1, target: nestedConvertible)
            nestedConvertible.populateNestedDescription(&childNested)
            result += childNested.description
        } else {
            result += "\(content)"
        }
        if !result.isEmpty {
            buffer.append(result)
        }
    }

    // MARK: - Build

    /// Returns the opening portion of the rendered description.
    public func buildOpening() -> String {
        if let customPrefix {
            return customPrefix
        }
        var result: String
        if !options.contains(.hideTypeName) {
            result = "\(type(of: target))"
        } else {
            result = ""
        }
        var hasClassIdentity = false
        if !options.contains(.hideClassAddress) {
            let dynamicType = type(of: target)
            if dynamicType is AnyObject.Type {
                let obj = target as AnyObject
                let address = UInt(bitPattern: ObjectIdentifier(obj))
                let addressString = "0x\(String(address, radix: 16, uppercase: false))"
                result += " <\(addressString)"
                hasClassIdentity = true
            }
        }
        if !options.contains(.hideIdentity),
           let identifiable = target as? any Identifiable {
            if hasClassIdentity {
                result += " \(identifiable.id)>"
            } else {
                result += " <\(identifiable.id)>"
            }
        } else if hasClassIdentity {
            result += ">"
        }
        result += result.isEmpty ? "" : " "
        result += "{"
        result += buffer.isEmpty ? "" : " "
        return result
    }

    /// Returns the body (joined ``buffer`` lines) of the rendered
    /// description. Respects ``Options/compact``.
    public func buildBody() -> String {
        guard !options.contains(.compact) else {
            return buffer.joined(separator: ", ")
        }
        let separator: String
        if buffer.isEmpty {
            separator = ""
        } else {
            let depth = depth + 1
            let indent = String(repeating: " ", count: 2)
            let indentWithDepth = String(repeating: indent, count: depth)
            separator = "\n" + indentWithDepth
        }
        return separator + buffer.joined(separator: separator)
    }

    /// Returns the closing portion of the rendered description.
    public func buildClosing() -> String {
        var result = customSuffix ?? "}"
        guard !buffer.isEmpty else {
            return result
        }
        let leading: String
        if options.contains(.compact) {
            leading = customSuffix == nil ? " " : ""
        } else {
            let indent = String(repeating: " ", count: 2)
            let indentWithDepth = String(repeating: indent, count: depth)
            leading = "\n\(indentWithDepth)"
        }
        result = leading + result
        return result
    }

    /// The fully rendered description: opening + body + closing.
    public var description: String {
        buildOpening() + buildBody() + buildClosing()
    }
}
