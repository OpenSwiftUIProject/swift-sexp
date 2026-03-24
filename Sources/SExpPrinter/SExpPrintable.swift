//
//  SExpPrintable.swift
//  SExpPrinter

public protocol SExpPrintable: CustomStringConvertible {
    var tag: String { get }
    func print(into printer: inout SExpPrinter)
}

extension SExpPrintable {
    public var description: String {
        var printer = SExpPrinter(tag: tag)
        print(into: &printer)
        return printer.end()
    }
}
