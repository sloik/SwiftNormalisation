/*:
 # Basics

 One value at a time. Add the SwiftNormalisation package as a
 playground dependency so the import resolves.
 */
import SwiftNormalisation

// Linear scaling extrapolates; clamped stops at the bounds.
Normalisation.scale(number: 90, minMeasure: 80, maxMeasure: 100, minScale: 0, maxScale: 100) // 50
Normalisation.scaleFrom0To1(number: 110, from: 80, to: 100)        // 1.5
Normalisation.clampedScaleFrom0To1(number: 110, from: 80, to: 100) // 1

// Degenerate range: defined, not a trap.
Normalisation.scaleFrom0To1(number: 5, from: 5, to: 5) // NaN

// Soft clamp into (0, 1): the S-curve.
Normalisation.sigmoid(number: -4) // ≈ 0.018
Normalisation.sigmoid(number: 0)  // 0.5
Normalisation.sigmoid(number: 4)  // ≈ 0.982

// How unusual is 190 cm against mean 175, sd 7?
Normalisation.zScore(number: 190, mean: 175, standardDeviation: 7) // ≈ 2.14

// Angles wrap.
Normalisation.normalisedAngleDegrees(370)   // 10
Normalisation.signedAngleDegrees(270)       // -90
Normalisation.cyclicDifference(from: 350, to: 10, period: 360) // +20
