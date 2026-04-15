//
//  SExpPrinter.swift
//  SExpPrinter

/// Builds an S-expression–formatted string incrementally, managing nesting
/// and indentation.
///
/// Use ``init(tag:singleLine:)`` to start a root expression, then call
/// ``push(_:)`` / ``pop()`` to nest, ``print(_:newline:)`` to emit atomic
/// values, and ``end()`` to finalize and return the string.
///
/// ```swift
/// var printer = SExpPrinter(tag: "root")
/// printer.push("child")
/// printer.print("value")
/// printer.pop()
/// let output = printer.end()
/// // (root
/// //   (child
/// //     value))
/// ```
public struct SExpPrinter {
    var output: String
    var depth: Int

    /// The current indentation string. Grows by two spaces per active
    /// nesting level.
    public internal(set) var indent: String

    /// Creates a new printer rooted at `tag`.
    ///
    /// - Parameters:
    ///   - tag: The root tag. Written immediately as `"(tag"`.
    ///   - singleLine: When `true`, the printer emits everything on one
    ///     line with spaces as separators; when `false` (the default),
    ///     each pushed tag or printed value appears on a new indented line.
    public init(tag: String, singleLine: Bool = false) {
        output = "(\(tag)"
        depth = singleLine ? 0 : 1
        indent = singleLine ? "" : "  "
    }

    /// Pops any remaining open levels and returns the accumulated output.
    ///
    /// After `end()`, subsequent calls continue appending to the same
    /// buffer at depth 0, which can be useful to concatenate sibling
    /// top-level expressions.
    public mutating func end() -> String {
        pop()
        return output
    }

    /// Emits an atomic value.
    ///
    /// - Parameters:
    ///   - string: The value to append.
    ///   - newline: When `true` (the default), the value goes on a new
    ///     indented line; when `false`, it is appended after a single
    ///     space. Ignored in single-line mode (always space-separated).
    public mutating func print(_ string: String, newline: Bool = true) {
        if newline, depth != 0 {
            output.append("\n")
            output.append(indent)
        } else {
            output.append(" ")
        }
        output.append(string)
    }

    /// Emits a newline and the current indent, producing a blank indented
    /// line. No-op in single-line mode.
    public mutating func newline() {
        guard depth != 0 else {
            return
        }
        output.append("\n")
        output.append(indent)
    }

    /// Opens a new nested expression `(tag`.
    ///
    /// In multi-line mode, increases the indent by two spaces.
    ///
    /// - Parameter tag: The tag to open.
    public mutating func push(_ tag: String) {
        if depth == 0 {
            output.append("(\(tag)")
        } else {
            output.append("\n\(indent)(\(tag)")
            depth += 1
            indent.append("  ")
        }
    }

    /// Closes the current nested expression by emitting a `)` and
    /// decreasing the indent.
    public mutating func pop() {
        if depth != 0 {
            depth -= 1
            indent.removeLast(2)
        }
        output.append(")")
    }
}
