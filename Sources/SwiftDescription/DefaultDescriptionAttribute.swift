//
//  DefaultDescriptionAttribute.swift
//  SwiftDescription

// MARK: - DefaultDescriptionAttribute

/// A named attribute that a ``CustomRecursiveStringConvertible`` type can
/// opt into or out of when emitting its recursive description.
///
/// These cases correspond to common visual attributes used when describing
/// view or layer trees. Conforming types declare which subset they emit by
/// returning a `Set<DefaultDescriptionAttribute>` from
/// ``CustomRecursiveStringConvertible/defaultDescriptionAttributes-swift.property``.
public enum DefaultDescriptionAttribute: String, CaseIterable {
    case rect
    case origin
    case startPoint
    case endPoint
    case transform
    case clips
    case cornerRadius
    case continuousCorners
    case opacity
    case borderWidth
    case borderColor
    case backgroundColor
    case compositingFilter
    case disableUpdates
    case shadowOpacity
    case shadowRadius
    case shadowColor
    case shadowOffset
    case shadowPath
    case shadowPathIsBounds
    case contentsCenter
    case contentsScaling
    case contentsMultiplyColor
    case colorScheme
    case filters
    case gradientType
    case gradientColors
    case gradientLocations
    case gradientInterpolations

    /// The complete set of attributes — equivalent to `Set(Self.allCases)`.
    public static var all: Set<DefaultDescriptionAttribute> {
        Set(Self.allCases)
    }

    /// Attributes that describe geometry: `rect`, `origin`, `startPoint`,
    /// `endPoint`, and `transform`.
    public static var geometry: Set<DefaultDescriptionAttribute> {
        [.rect, .origin, .startPoint, .endPoint, .transform]
    }

    /// Attributes related to corner rounding: `cornerRadius` and
    /// `continuousCorners`.
    public static var relatedToCornerRadius: Set<DefaultDescriptionAttribute> {
        [.cornerRadius, .continuousCorners]
    }
}
