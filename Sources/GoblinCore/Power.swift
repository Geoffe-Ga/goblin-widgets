import Foundation

/// The exponent in the sRGB transfer function, kept apart so Palette.swift needs no Foundation.
func pow24(_ base: Double) -> Double { pow(base, 2.4) }
