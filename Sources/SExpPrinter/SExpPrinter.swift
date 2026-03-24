//
//  SExpPrinter.swift
//  SExpPrinter

public struct SExpPrinter {
    var output: String
    var depth: Int
    public internal(set) var indent: String

    public init(tag: String, singleLine: Bool = false) {
        output = "(\(tag)"
        depth = singleLine ? 0 : 1
        indent = singleLine ? "" : "  "
    }

    public mutating func end() -> String {
        pop()
        return output
    }

    public mutating func print(_ string: String, newline: Bool = true) {
        if newline, depth != 0 {
            output.append("\n")
            output.append(indent)
        } else {
            output.append(" ")
        }
        output.append(string)
    }

    public mutating func newline() {
        guard depth != 0 else {
            return
        }
        output.append("\n")
        output.append(indent)
    }

    public mutating func push(_ tag: String) {
        if depth == 0 {
            output.append("(\(tag)")
        } else {
            output.append("\n\(indent)(\(tag)")
            depth += 1
            indent.append("  ")
        }
    }

    public mutating func pop() {
        if depth != 0 {
            depth -= 1
            indent.removeLast(2)
        }
        output.append(")")
    }
}
