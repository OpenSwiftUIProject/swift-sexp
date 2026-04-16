//
//  SExpPrintable.swift
//  SExpPrinter

/// A type whose ``description`` is an S-expression rendered via
/// ``SExpPrinter``.
///
/// Conforming types declare a ``tag`` and implement ``print(into:)`` to
/// emit their contents. The default ``description`` wraps those into a
/// fresh ``SExpPrinter``.
///
/// ```swift
/// struct Node: SExpPrintable {
///     var tag: String { "Node" }
///     func print(into printer: inout SExpPrinter) {
///         printer.print("key=value")
///     }
/// }
///
/// print(Node()) // (Node key=value)
/// ```
public protocol SExpPrintable: CustomStringConvertible {
    /// The tag that wraps this value's S-expression.
    var tag: String { get }

    /// Writes this value's contents into `printer`. The printer already
    /// has `(tag` emitted; the implementation should append children via
    /// ``SExpPrinter/push(_:)`` / ``SExpPrinter/print(_:newline:)`` and
    /// never pop the outermost level — ``SExpPrinter/end()`` closes it.
    ///
    /// - Parameter printer: The printer to write into.
    func print(into printer: inout SExpPrinter)
}

extension SExpPrintable {
    /// Renders this value as an S-expression.
    public var description: String {
        var printer = SExpPrinter(tag: tag)
        print(into: &printer)
        return printer.end()
    }
}
