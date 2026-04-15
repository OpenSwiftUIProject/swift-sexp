//
//  DefaultDescriptionAttribute.swift
//  SwiftDescription

// MARK: - DefaultDescriptionAttribute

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

    public static var all: Set<DefaultDescriptionAttribute> {
        Set(Self.allCases)
    }

    public static var geometry: Set<DefaultDescriptionAttribute> {
        [.rect, .origin, .startPoint, .endPoint, .transform]
    }

    public static var relatedToCornerRadius: Set<DefaultDescriptionAttribute> {
        [.cornerRadius, .continuousCorners]
    }
}
