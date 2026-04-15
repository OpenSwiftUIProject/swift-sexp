//
//  CustomRecursiveStringConvertible.swift
//  SwiftDescription

import Foundation

// MARK: - CustomRecursiveStringConvertible

/// A type that can render itself as an XML-shaped recursive description.
///
/// Conforming types are rendered as nested elements with sorted attributes.
/// Leaf nodes render as self-closing tags (`<Name attr="value" />`); nodes
/// with children render with opening and closing tags. Use
/// ``recursiveDescription`` to obtain the rendered string.
///
/// ```swift
/// struct View: CustomRecursiveStringConvertible {
///     var descriptionName: String { "View" }
///     var descriptionAttributes: [(name: String, value: String)] {
///         [("alpha", "1.0")]
///     }
/// }
///
/// print(View().recursiveDescription)
/// // <View alpha="1.0" />
/// ```
public protocol CustomRecursiveStringConvertible {
    /// The tag name used when rendering this value. Defaults to the
    /// unqualified type name.
    var descriptionName: String { get }

    /// Attribute name/value pairs to render on this value's tag. Attributes
    /// are sorted by name and XML-escaped when rendered.
    var descriptionAttributes: [(name: String, value: String)] { get }

    /// The set of ``DefaultDescriptionAttribute`` names this value opts into
    /// when constructing its attribute list. Defaults to
    /// ``DefaultDescriptionAttribute/all``.
    var defaultDescriptionAttributes: Set<DefaultDescriptionAttribute> { get }

    /// Nested values rendered beneath this one as XML children.
    var descriptionChildren: [any CustomRecursiveStringConvertible] { get }

    /// When `true`, this value is skipped while rendering a parent's
    /// children. Defaults to `false`.
    var hideFromDescription: Bool { get }
}

extension CustomRecursiveStringConvertible {
    /// Default: all of ``DefaultDescriptionAttribute/all``.
    public var defaultDescriptionAttributes: Set<DefaultDescriptionAttribute> {
        DefaultDescriptionAttribute.all
    }

    /// Default: no children.
    public var descriptionChildren: [any CustomRecursiveStringConvertible] {
        []
    }

    /// Default: `false`.
    public var hideFromDescription: Bool {
       false
    }
}

extension CustomRecursiveStringConvertible {
    /// Default: the unqualified type name derived by ``recursiveDescriptionName(_:)``.
    public var descriptionName: String {
        recursiveDescriptionName(Self.self)
    }

    /// Default: an empty attribute list.
    public var descriptionAttributes: [(name: String, value: String)] {
        []
    }

    /// A multi-line XML-shaped description starting at this value.
    public var recursiveDescription: String {
        _recursiveDescription(indent: 0, rounded: false)
    }

    /// A multi-line XML-shaped description where numeric attribute values
    /// are quantized to 1/256 and tuples of four numbers tagged with
    /// "color" are replaced by a named color when they match.
    public var roundedRecursiveDescription: String {
        _recursiveDescription(indent: 0, rounded: true)
    }

    /// Renders the recursive description with an explicit indent level.
    ///
    /// This is the underlying implementation shared by
    /// ``recursiveDescription`` and ``roundedRecursiveDescription``. The
    /// leading underscore is preserved for source-level compatibility with
    /// the original OpenSwiftUICore API and to indicate that callers should
    /// prefer the property accessors above.
    ///
    /// - Parameters:
    ///   - indent: Starting indent level, in units of four spaces.
    ///   - rounded: When `true`, apply ``Swift/Sequence/roundedAttributes()``
    ///     to each node's attributes.
    /// - Returns: The rendered description, terminated by a newline.
    public func _recursiveDescription(
        indent: Int,
        rounded: Bool
    ) -> String {
        let indentString = repeatElement("    ", count: indent).joined()
        var attributes = descriptionAttributes
        if rounded {
            attributes = attributes.roundedAttributes()
        }
        attributes.append(contentsOf: indent == 0 ? topLevelAttributes : [])
        let sortedAttributes = attributes.sorted { $0.name < $1.name }
        let attributeString = sortedAttributes.isEmpty ? "" : " " + sortedAttributes
            .map {
                let escapedName = $0.name
                    .components(separatedBy: .whitespacesAndNewlines)
                    .joined(separator: "_")
                    .escapeXML()
                let escapedValue = $0.value.escapeXML()
                return #"\#(escapedName)="\#(escapedValue)""#
            }
            .joined(separator: " ")
        let escapedName = descriptionName
            .components(separatedBy: .whitespacesAndNewlines)
            .joined(separator: "_")
            .escapeXML()
        let mark = "\(indentString)<\(escapedName)\(attributeString)"
        if descriptionChildren.isEmpty {
            return "\(mark) />\n"
        } else {
            var result = "\(mark)>\n"
            for child in descriptionChildren {
                guard !child.hideFromDescription else { continue }
                result.append(child._recursiveDescription(indent: indent &+ 1, rounded: rounded))
            }
            result.append("\(indentString)")
            result.append("</\(escapedName)>\n")
            return result
        }
    }

    /// Attributes emitted on the root element only.
    ///
    /// Default: an empty list. Types can override this to inject
    /// environment-level context that should not appear on nested children.
    public var topLevelAttributes: [(name: String, value: String)] {
        []
    }
}

// MARK: - BridgeStringConvertible

/// A type that forwards recursive description of a bridged representation.
///
/// Use this when a wrapper type needs to publish a description derived from
/// some inner, already-``CustomRecursiveStringConvertible`` children —
/// typically across an Obj-C / Swift or framework bridge.
public protocol BridgeStringConvertible {
    /// The bridged child values to include in a recursive description.
    var bridgeDescriptionChildren: [any CustomRecursiveStringConvertible] { get }
}

extension BridgeStringConvertible {
    /// Default: no bridged children.
    public var bridgeDescriptionChildren: [any CustomRecursiveStringConvertible] { [] }
}

// MARK: - recursiveDescriptionName

/// Returns the unqualified, generic-stripped name of `type`.
///
/// - Removes a leading `(` and the module qualifier (`(Module in
///   _abc).Type` → `Type`).
/// - Removes a trailing generic parameter list (`Array<Int>` → `Array`).
///
/// - Parameter type: The type to describe.
/// - Returns: The short type name suitable for a description tag.
public func recursiveDescriptionName(_ type: any Any.Type) -> String {
    var name = "\(type)"
    if name.first == "(" {
        var substring = name.dropFirst()
        if let spaceIndex = substring.firstIndex(of: " ") {
            substring.removeSubrange(spaceIndex...)
        }
        name = String(substring)
    }
    if let angleIndex = name.firstIndex(of: "<") {
        name = String(name[..<angleIndex])
    }
    return name
}

// MARK: - String + Extension

extension String {
    /// Parses a parenthesized tuple literal of `Double` values.
    ///
    /// Accepts forms such as `"(1.0, 2.0)"`, `"(x: 1.0, y: 2.0)"`, and
    /// mixed-label variants. Whitespace around elements and labels is
    /// trimmed. An element without a label uses an empty `label` string.
    ///
    /// - Returns: An array of `(label, value)` pairs, or `nil` when the
    ///   input is not wrapped in `(...)` or any element fails to parse as
    ///   `Double`. Returns an empty array for `"()"`.
    public func tupleOfDoubles() -> [(label: String, value: Double)]? {
        guard let first, first == "(",
              let last, last == ")"
        else { return nil }

        func decomposeTuple() -> (labels: [String], values: [String]) {
            let inner = dropFirst().dropLast()
            let parts = inner.split(separator: ",", omittingEmptySubsequences: true)
            var labels: [String] = []
            var values: [String] = []
            for part in parts {
                if let colonIndex = part.firstIndex(of: ":") {
                    let label = String(part[..<colonIndex]).trimmingCharacters(in: .whitespaces)
                    let value = String(part[part.index(after: colonIndex)...]).trimmingCharacters(in: .whitespaces)
                    labels.append(label)
                    values.append(value)
                } else {
                    labels.append("")
                    values.append(part.trimmingCharacters(in: .whitespaces))
                }
            }
            return (labels: labels, values: values)
        }

        let (labels, values) = decomposeTuple()
        var doubles: [Double] = []
        for valueString in values {
            guard let value = Double(valueString) else {
                return nil
            }
            doubles.append(value)
        }
        guard labels.count == doubles.count else { return nil }
        return zip(labels, doubles).map { (label: $0, value: $1) }
    }

    /// Returns a copy with XML-reserved characters replaced by their
    /// numeric-character-reference escapes.
    ///
    /// Escapes `"`, `&`, `'`, `<`, and `>`; replaces newline (`\n`) and
    /// carriage return (`\r`) with their backslash-escaped forms.
    public func escapeXML() -> String {
        var result = ""
        result.reserveCapacity(count)
        for char in self {
            switch char {
            case "\"": result.append("&quot;")
            case "&": result.append("&amp;")
            case "'": result.append("&apos;")
            case "<": result.append("&lt;")
            case ">": result.append("&gt;")
            case "\n": result.append("\\n")
            case "\r": result.append("\\r")
            default: result.append(char)
            }
        }
        return result
    }
}

// MARK: - Sequence.roundedAttributes

extension Sequence where Element == (name: String, value: String) {
    /// Returns a copy of the attribute list with numeric values quantized
    /// to 1/256 and RGBA color tuples replaced by their named color when
    /// matched.
    ///
    /// - Scalar values parseable as `Double` are rounded to the nearest
    ///   multiple of `1/256`.
    /// - Tuples of `Double`s (e.g., `"(x: 10.12, y: 20.98)"`) have each
    ///   component rounded and are reformatted.
    /// - Four-element tuples on an attribute whose name contains `"color"`
    ///   (case-insensitive) are additionally matched against the built-in
    ///   named colors (`"red"`, `"clear"`, `"system-red"`, etc.). A match
    ///   replaces the tuple with the color name.
    /// - Non-numeric values are returned unchanged.
    public func roundedAttributes() -> [(name: String, value: String)] {
        map { (name, value) in
            if let doubleValue = Double(value) {
                let rounded = round(doubleValue * 256.0) / 256.0
                return (name: name, value: rounded.description)
            } else if let tupleValues = value.tupleOfDoubles() {
                let roundedTuple = tupleValues.map { (label: $0.label, value: round($0.value * 256.0) / 256.0) }
                if roundedTuple.count == 4,
                   name.range(of: "color", options: .caseInsensitive) != nil
                {
                    let floats = roundedTuple.map { Float($0.value) }
                    if let colorName = colorNameForColorComponents(floats[0], floats[1], floats[2], floats[3]) {
                        return (name: name, value: colorName)
                    }
                }
                let parts: [String] = roundedTuple.map { item in
                    if item.label.isEmpty {
                        return "\(item.value)"
                    } else {
                        return "\(item.label): \(item.value)"
                    }
                }
                return (name: name, value: "(" + parts.joined(separator: ", ") + ")")
            } else {
                return (name, value)
            }
        }
    }
}

// MARK: - colorNameForColorComponents

func colorNameForColorComponents(_ r: Float, _ g: Float, _ b: Float, _ a: Float) -> String? {
    if r == 0 && g == 0 && b == 0 {
        if a == 0 {
            return "clear"
        } else if a == 1 {
            return "black"
        }
    }
    if r == 1 && g == 1 && b == 1 && a == 1 {
        return "white"
    } else if r == 8.0 / 256.0 && g == 8.0 / 256.0 && b == 8.0 / 256.0 && a == 1 {
        return "gray"
    } else if r == 1 && g == 0 && b == 0 && a == 1 {
        return "red"
    } else if r == 1 && g == 11.0 / 256.0 && b == 11.0 / 256.0 && a == 1 {
        return "system-red"
    } else if r == 1 && g == 15.0 / 256.0 && b == 11.0 / 256.0 && a == 1 {
        return "system-red-dark"
    } else if r == 0 && g == 1 && b == 0 && a == 1 {
        return "green"
    } else if r == 0 && g == 0 && b == 1 && a == 1 {
        return "blue"
    } else if r == 1 && g == 1 && b == 0 && a == 1 {
        return "yellow"
    } else if r == 55.0 / 256.0 && g == 0 && b == 55.0 / 256.0 && a == 1 {
        return "purple"
    } else if r == 1 && g == 55.0 / 256.0 && b == 0 && a == 1 {
        return "orange"
    } else if r == 0 && g == 1 && b == 1 && a == 1 {
        return "teal"
    } else if r == 55.0 / 256.0 && g == 55.0 / 256.0 && b == 1 && a == 1 {
        return "indigo"
    } else if r == 1 && g == 0 && b == 55.0 / 256.0 && a == 1 {
        return "pink"
    } else if r == 12.0 / 256.0 && g == 12.0 / 256.0 && b == 14.0 / 256.0 && a == 64.0 / 256.0 {
        return "brown"
    } else if r == 12.0 / 256.0 && g == 12.0 / 256.0 && b == 14.0 / 256.0 && a == 76.0 / 256.0 {
        return "placeholder-text"
    } else {
        return nil
    }
}

// MARK: - Color.Resolved.name

#if OPENSWIFTUI
public import OpenSwiftUICore

extension Color.Resolved {
    /// The name of this resolved color when it matches a built-in named
    /// color (after quantizing each component to the nearest 1/256); `nil`
    /// otherwise.
    ///
    /// Recognized names include `"clear"`, `"black"`, `"white"`, `"gray"`,
    /// `"red"`, `"green"`, `"blue"`, `"yellow"`, `"teal"`, `"purple"`,
    /// `"orange"`, `"indigo"`, `"pink"`, `"brown"`, `"system-red"`,
    /// `"system-red-dark"`, and `"placeholder-text"`.
    ///
    /// Available only when the `OpenSwiftUI` package trait is enabled.
    public var name: String? {
        @inline(__always)
        func quantize(_ value: Float) -> Float {
            round(value * 256.0) / 256.0
        }
        return colorNameForColorComponents(
            quantize(linearRed),
            quantize(linearGreen),
            quantize(linearBlue),
            quantize(opacity)
        )
    }
}
#elseif canImport(SwiftUI, _underlyingVersion: 7.0.0)
public import SwiftUI

@available(iOS 26.0, macOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Color.ResolvedHDR {
    /// The name of this resolved HDR color when it matches a built-in
    /// named color (after quantizing each component to the nearest 1/256);
    /// `nil` otherwise.
    ///
    /// Available on Apple platforms with SwiftUI 7.0+ (iOS 26 / macOS 26 /
    /// tvOS 26 / watchOS 26 / visionOS 26) when the `OpenSwiftUI` package
    /// trait is disabled.
    public var name: String? {
        @inline(__always)
        func quantize(_ value: Float) -> Float {
            round(value * 256.0) / 256.0
        }
        return colorNameForColorComponents(
            quantize(linearRed),
            quantize(linearGreen),
            quantize(linearBlue),
            quantize(opacity)
        )
    }
}
#endif
