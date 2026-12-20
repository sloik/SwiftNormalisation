/*:
 # Collections

 Whole datasets, including the outlier case.
 */
import SwiftNormalisation

let salaries = [10.0, 20, 30, 60]
Normalisation.minMaxNormalised(salaries)  // [0, 0.2, 0.4, 1]
Normalisation.zScoreNormalised(salaries)  // mean 0, sd 1
Normalisation.rankNormalised(salaries)    // [0, 1/3, 2/3, 1]

// One outlier squashes min-max; robust scaling does not care.
let withOutlier = [10.0, 11, 12, 13, 1000]
Normalisation.minMaxNormalised(withOutlier)
Normalisation.robustNormalised(withOutlier)
Normalisation.winsorisedMinMaxNormalised(withOutlier)

// Weights that sum to 1.
Normalisation.softmax([1.0, 2, 3])
Normalisation.softmax([1.0, 2, 3]).reduce(0, +) // 1

// Constant data: defined contract, all NaN for spread methods.
Normalisation.minMaxNormalised([7.0, 7, 7]) // [NaN, NaN, NaN]
Normalisation.l2Normalised([0.0, 0])        // [0, 0] — zero stays zero
