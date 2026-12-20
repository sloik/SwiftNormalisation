# API index

Every public declaration in the library, generated from source by `tools/generate_api_index.py`. If it is not listed here, it is not public API. Contracts and guidance: [AGENT-GUIDE.md](AGENT-GUIDE.md). Examples: [EXAMPLES.md](EXAMPLES.md).

## DomainNormalisations.swift

- `public static func piecewiseLinearScale( number: Double, stops: [(input: Double, output: Double)], clamped: Bool = false ) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:17`
- `public static func smoothstep(number: Double, from min: Double, to max: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:42`
- `public static func smootherstep(number: Double, from min: Double, to max: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:51`
- `public static func gammaScale( number: Double, from min: Double, to max: Double, gamma: Double ) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:63`
- `public static func scaleToMinus1To1(number: Double, from min: Double, to max: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:71`
- `public static func wrapped(number: Double, period: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:80`
- `public static func wrappedToSigned(number: Double, period: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:89`
- `public static func normalisedAngleDegrees(_ degrees: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:96`
- `public static func signedAngleDegrees(_ degrees: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:101`
- `public static func normalisedAngleRadians(_ radians: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:106`
- `public static func cyclicDifference(from: Double, to: Double, period: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:112`
- `public static func normalCDF(number: Double, mean: Double = 0, standardDeviation: Double = 1) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:121`
- `public static func probit(probability: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:133`
- `public static func empiricalCDF(_ values: [Double], at number: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:140`
- `public static func quantileMapped(_ values: [Double], toReference reference: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:150`
- `public static func histogramEqualised(_ values: [Double], levels: Int = 256) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:175`
- `public static func contrastStretched( _ values: [Double], lowerQuantile: Double = 0.02, upperQuantile: Double = 0.98 ) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:185`
- `public static func signedLog1p(number: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:194`
- `public static func signedSquareRoot(number: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:199`
- `public static func probabilityNormalised(_ weights: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:208`
- `public static func sparsemax(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:220`
- `public static func clippedZScoreNormalised(_ values: [Double], limit: Double = 3) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:239`
- `public static func peakNormalised(_ values: [Double], targetPeak: Double = 1) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:249`
- `public static func rmsNormalised(_ values: [Double], targetRMS: Double) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:258`
- `public static func indexed(_ values: [Double], baseIndex: Int = 0, base: Double = 100) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:277`
- `public static func rmsNormalisedRows( _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0 ) -> [[Double]]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:293`
- `public static func instanceNormalised( _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0 ) -> [[Double]]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:310`
- `public static func groupNormalised( _ rows: [[Double]], groups: Int, epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0 ) -> [[Double]]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:321`
- `public struct QuantileScaler: Sendable, Equatable, Codable`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:347`
- `public let sortedTrainingValues: [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:349`
- `public init?(fitting values: [Double])`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:351`
- `public func transform(_ number: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:359`
- `public func transform(_ values: [Double]) -> [Double] { values.map(transform) }`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:375`
- `public func transformToNormal(_ number: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:378`
- `public func inverseTransform(_ probability: Double) -> Double`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:384`
- `public func inverseTransform(_ probabilities: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/DomainNormalisations.swift:388`

## MemoryAwareNormalisations.swift

- `public enum MemoryStrategy: Sendable, Equatable`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:39`
- `public static func minMaxNormaliseInPlace( _ values: inout [Double], execution: Execution )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:60`
- `public static func zScoreNormaliseInPlace( _ values: inout [Double], execution: Execution )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:77`
- `public static func robustNormaliseInPlace( _ values: inout [Double], execution: Execution )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:92`
- `public static func l1NormaliseInPlace( _ values: inout [Double], execution: Execution )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:109`
- `public static func l2NormaliseInPlace( _ values: inout [Double], execution: Execution )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:124`
- `public static func softmaxInPlace( _ values: inout [Double], execution: Execution )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:143`
- `public static func sigmoidInPlace( _ values: inout [Double], execution: Execution )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:158`
- `public static func minMaxNormalised( _ values: [Double], memory: MemoryStrategy, execution: Execution = .serial ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:173`
- `public static func zScoreNormalised( _ values: [Double], memory: MemoryStrategy, execution: Execution = .serial ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:194`
- `public static func forEachChunk( _ values: [Double], chunkSize: Int, _ body: (ArraySlice<Double>) -> Void )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:218`
- `public static func transformChunksInPlace( _ values: inout [Double], chunkSize: Int, _ body: (inout ArraySlice<Double>) -> Void )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:237`
- `public static func fusedMinMaxNormaliseInPlace( _ values: inout [Double], execution: Execution = .serial, then transform: @escaping (Double) -> Double )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:260`
- `public static func fusedZScoreNormaliseInPlace( _ values: inout [Double], execution: Execution = .serial, then transform: @escaping (Double) -> Double )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:277`
- `public static func fusedMinMaxNormalised( _ values: [Double], execution: Execution = .serial, then transform: @escaping (Double) -> Double ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:293`
- `public static func fusedZScoreNormalised( _ values: [Double], execution: Execution = .serial, then transform: @escaping (Double) -> Double ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:304`
- `public static func fusedMinMaxSigmoid( _ values: [Double], execution: Execution = .serial ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:313`
- `public static func fusedMinMaxSigmoidInPlace( _ values: inout [Double], execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:320`
- `public static func fusedZScoreSigmoid( _ values: [Double], execution: Execution = .serial ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:330`
- `public static func fusedZScoreSigmoidInPlace( _ values: inout [Double], execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:337`
- `public static func fusedZScoreTanh( _ values: [Double], execution: Execution = .serial ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:346`
- `public static func fusedZScoreTanhInPlace( _ values: inout [Double], execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:353`
- `public static func fusedZScoreClamped( _ values: [Double], limit: Double = 3, execution: Execution = .serial ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:365`
- `public static func fusedZScoreClampedInPlace( _ values: inout [Double], limit: Double = 3, execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:375`
- `public static func sigmoidFloatNative(number: Float) -> Float`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:389`
- `public static func sigmoidFloatNative( _ values: [Float], execution: Execution = .serial ) -> [Float]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:401`
- `public static func sigmoidFloatInPlace( _ values: inout [Float], execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:410`
- `public static func minMaxNormalisedFloatNative( _ values: [Float], execution: Execution = .serial ) -> [Float]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:421`
- `public static func minMaxNormaliseFloatInPlace( _ values: inout [Float], execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:431`
- `public static func zScoreNormalisedFloatNative( _ values: [Float], execution: Execution = .serial ) -> [Float]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:449`
- `public static func zScoreNormaliseFloatInPlace( _ values: inout [Float], execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:459`
- `public static func softmaxFloatNative( _ values: [Float], execution: Execution = .serial ) -> [Float]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:483`
- `public static func softmaxFloatInPlace( _ values: inout [Float], execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:493`
- `public static func scale( _ numbers: SIMD8<Float>, minMeasure: Float, maxMeasure: Float, minScale: Float, maxScale: Float ) -> SIMD8<Float>`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:512`
- `public static func sigmoid(_ numbers: SIMD8<Float>) -> SIMD8<Float>`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:521`
- `public static func sigmoid(_ numbers: SIMD4<Float>) -> SIMD4<Float>`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:531`
- `public static func linearTransformSIMDInPlace( _ values: inout [Double], offset: Double, factor: Double, execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:544`
- `public static func linearTransformSIMDInPlace( _ values: inout [Float], offset: Float, factor: Float, execution: Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:578`
- `public typealias MemoryStrategy = Normalisation.MemoryStrategy`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:973`
- `public struct StreamingNormaliser: Sendable`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:989`
- `public init() {}`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:992`
- `public var count: Int { statistics.count }`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1009`
- `public var ignoredCount: Int { statistics.ignoredCount }`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1010`
- `public var minimum: Double { statistics.minimum }`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1011`
- `public var maximum: Double { statistics.maximum }`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1012`
- `public var mean: Double { statistics.mean }`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1013`
- `public var standardDeviation: Double { statistics.standardDeviation }`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1014`
- `public func transformMinMax(_ value: Double) -> Double`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1018`
- `public func transformZScore(_ value: Double) -> Double`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1023`
- `public func transformMinMax( _ values: [Double], execution: Normalisation.Execution = .serial ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1031`
- `public func transformMinMaxInPlace( _ values: inout [Double], execution: Normalisation.Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1041`
- `public func transformZScore( _ values: [Double], execution: Normalisation.Execution = .serial ) -> [Double]`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1058`
- `public func transformZScoreInPlace( _ values: inout [Double], execution: Normalisation.Execution = .serial )`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1068`
- `public struct ChunkedTransformer`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1089`
- `public let chunkSize: Int`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1090`
- `public init?(chunkSize: Int)`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1094`
- `public var bufferCapacity: Int { buffer.capacity }`  
  `Sources/SwiftNormalisation/MemoryAwareNormalisations.swift:1101`

## NormalisationConfigurations.swift

- `public enum NaNPolicy: Sendable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:20`
- `public enum Dispersion: Sendable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:32`
- `public enum Execution: Sendable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:39`
- `public static func sigmoid(number: Double, steepness: Double, center: Double = 0) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:52`
- `public static func logistic(number: Double, steepness: Double = 1, center: Double = 0) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:58`
- `public static func softmax(_ values: [Double], temperature: Double) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:65`
- `public static func logSoftmax(_ values: [Double], temperature: Double) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:71`
- `public static func signedPower(number: Double, exponent: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:79`
- `public static func signedPowerNormalised(_ values: [Double], exponent: Double) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:85`
- `public static func mean(_ values: [Double]) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:94`
- `public static func median(_ values: [Double]) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:100`
- `public static func variance(_ values: [Double], dispersion: Dispersion = .population) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:106`
- `public static func standardDeviation( _ values: [Double], dispersion: Dispersion = .population ) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:124`
- `public static func interquartileRange(_ values: [Double]) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:129`
- `public static func medianAbsoluteDeviation(_ values: [Double]) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:135`
- `public static func trimmedMean(_ values: [Double], trimmingProportion: Double = 0.1) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:142`
- `public static func midrange(_ values: [Double]) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:154`
- `public static func zScoreNormalised( _ values: [Double], dispersion: Dispersion ) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:168`
- `public static func robustNormalised( _ values: [Double], lowerQuantile: Double, upperQuantile: Double ) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:184`
- `public static func madNormalised( _ values: [Double], consistencyConstant: Double = 1.4826 ) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:202`
- `public static func imputed(_ values: [Double], policy: NaNPolicy) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:216`
- `public static func minMaxNormalised(_ values: [Double], nanPolicy: NaNPolicy) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:229`
- `public static func zScoreNormalised( _ values: [Double], nanPolicy: NaNPolicy, dispersion: Dispersion = .population ) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:236`
- `public static func robustNormalised(_ values: [Double], nanPolicy: NaNPolicy) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:241`
- `public static func lpNormalised(_ values: [Double], p: Double) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:273`
- `public static func rmsNormalised(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:284`
- `public static func meanCentred(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:294`
- `public static func paretoScaled(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:303`
- `public static func vastScaled(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:314`
- `public static func rangeScaled(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:326`
- `public static func estimatedBoxCoxLambda( _ values: [Double], searchRange: ClosedRange<Double> = -2...2 ) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:341`
- `public static func estimatedYeoJohnsonLambda( _ values: [Double], searchRange: ClosedRange<Double> = -2...2 ) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:359`
- `public static func boxCoxAutoNormalised( _ values: [Double] ) -> (values: [Double], lambda: Double)`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:379`
- `public static func yeoJohnsonAutoNormalised( _ values: [Double] ) -> (values: [Double], lambda: Double)`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:389`
- `public static func inverseScale( number: Double, minMeasure: Double, maxMeasure: Double, minScale: Double, maxScale: Double ) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:430`
- `public static func inverseZScore( number: Double, mean: Double, standardDeviation: Double ) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:438`
- `public static func logit(probability: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:446`
- `public static func inverseSigmoid(probability: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:452`
- `public static func inverseBoxCox(number: Double, lambda: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:458`
- `public static func inverseYeoJohnson(number: Double, lambda: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:467`
- `public static func inverseSoftsign(number: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:482`
- `public static func inverseTanh(number: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:488`
- `public static func normaliseByGroup<Key: Hashable>( _ values: [Double], by keys: [Key], using transform: ([Double]) -> [Double] ) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:501`
- `public static func minMaxNormalisedByGroup<Key: Hashable>( _ values: [Double], by keys: [Key] ) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:519`
- `public static func zScoreNormalisedByGroup<Key: Hashable>( _ values: [Double], by keys: [Key] ) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:526`
- `public static func normaliseRows( _ rows: [[Double]], using transform: ([Double]) -> [Double] ) -> [[Double]]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:534`
- `public static func normaliseColumns( _ rows: [[Double]], using transform: ([Double]) -> [Double] ) -> [[Double]]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:542`
- `public static func minMaxNormalisedColumns(_ rows: [[Double]]) -> [[Double]]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:559`
- `public static func zScoreNormalisedColumns(_ rows: [[Double]]) -> [[Double]]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:564`
- `public static func minMaxNormaliseInPlace(_ values: inout [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:578`
- `public static func zScoreNormaliseInPlace(_ values: inout [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:581`
- `public static func robustNormaliseInPlace(_ values: inout [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:584`
- `public static func l1NormaliseInPlace(_ values: inout [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:587`
- `public static func l2NormaliseInPlace(_ values: inout [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:590`
- `public static func softmaxInPlace(_ values: inout [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:593`
- `public static func sigmoidInPlace(_ values: inout [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:596`
- `public static func map( _ values: [Double], execution: Execution, _ transform: @escaping (Double) -> Double ) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:606`
- `public static func sigmoid(_ values: [Double], execution: Execution) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:617`
- `public static func minMaxNormalised(_ values: [Double], execution: Execution) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:623`
- `public static func zScoreNormalised(_ values: [Double], execution: Execution) -> [Double]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:634`
- `public static func scaleFloat( number: Float, minMeasure: Float, maxMeasure: Float, minScale: Float, maxScale: Float ) -> Float`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:679`
- `public static func sigmoidFloat(number: Float) -> Float`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:686`
- `public static func zScoreFloat(number: Float, mean: Float, standardDeviation: Float) -> Float`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:691`
- `public static func minMaxNormalisedFloat(_ values: [Float]) -> [Float]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:697`
- `public static func zScoreNormalisedFloat(_ values: [Float]) -> [Float]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:702`
- `public static func softmaxFloat(_ values: [Float]) -> [Float]`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:707`
- `public static func scale( _ numbers: SIMD4<Double>, minMeasure: Double, maxMeasure: Double, minScale: Double, maxScale: Double ) -> SIMD4<Double>`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:716`
- `public static func sigmoid(_ numbers: SIMD4<Double>) -> SIMD4<Double>`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:724`
- `public struct MinMaxScaler: Sendable, Equatable, Codable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:740`
- `public let minimum: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:741`
- `public let maximum: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:742`
- `public let outputMinimum: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:743`
- `public let outputMaximum: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:744`
- `public init?(fitting values: [Double], outputRange: ClosedRange<Double> = 0...1)`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:746`
- `public func transform(_ number: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:757`
- `public func transform(_ values: [Double]) -> [Double] { values.map(transform) }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:761`
- `public func inverseTransform(_ number: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:762`
- `public func inverseTransform(_ values: [Double]) -> [Double] { values.map(inverseTransform) }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:766`
- `public struct StandardScaler: Sendable, Equatable, Codable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:770`
- `public let mean: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:771`
- `public let standardDeviation: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:772`
- `public init?(fitting values: [Double], dispersion: Normalisation.Dispersion = .population)`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:775`
- `public func transform(_ number: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:783`
- `public func transform(_ values: [Double]) -> [Double] { values.map(transform) }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:786`
- `public func inverseTransform(_ number: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:787`
- `public func inverseTransform(_ values: [Double]) -> [Double] { values.map(inverseTransform) }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:791`
- `public struct RobustScaler: Sendable, Equatable, Codable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:795`
- `public let median: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:796`
- `public let interquartileRange: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:797`
- `public init?(fitting values: [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:799`
- `public func transform(_ number: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:807`
- `public func transform(_ values: [Double]) -> [Double] { values.map(transform) }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:811`
- `public func inverseTransform(_ number: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:812`
- `public func inverseTransform(_ values: [Double]) -> [Double] { values.map(inverseTransform) }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:815`
- `public struct MaxAbsScaler: Sendable, Equatable, Codable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:820`
- `public let scale: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:821`
- `public init?(fitting values: [Double])`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:823`
- `public func transform(_ number: Double) -> Double { number / scale }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:830`
- `public func transform(_ values: [Double]) -> [Double] { values.map(transform) }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:831`
- `public func inverseTransform(_ number: Double) -> Double { number * scale }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:832`
- `public func inverseTransform(_ values: [Double]) -> [Double] { values.map(inverseTransform) }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:833`
- `public struct OnlineStatistics: Sendable, Equatable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:842`
- `public init() {}`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:850`
- `public func merged(with other: OnlineStatistics) -> OnlineStatistics`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:867`
- `public var variance: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:883`
- `public var sampleVariance: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:886`
- `public var standardDeviation: Double { variance.squareRoot() }`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:889`
- `public func zScore(_ value: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:892`
- `public func minMaxNormalised(_ value: Double) -> Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:897`
- `public struct ExponentialMovingAverage: Sendable, Equatable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:905`
- `public let alpha: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:906`
- `public init?(alpha: Double)`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:910`
- `public struct StreamingQuantile: Sendable`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:928`
- `public let probability: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:929`
- `public init?(probability: Double)`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:937`
- `public var estimate: Double`  
  `Sources/SwiftNormalisation/NormalisationConfigurations.swift:1007`

## SwiftNormalisation.swift

- `public enum Normalisation`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:8`
- `public static func scale( number: Double, minMeasure: Double, maxMeasure: Double, minScale: Double, maxScale: Double ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:50`
- `public static func scaleFrom0To1( number: Double, from min: Double, to max: Double ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:71`
- `public static func scaleFrom0To100( number: Double, measureRange: ClosedRange<Double> ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:89`
- `public static func clampedScale( number: Double, minMeasure: Double, maxMeasure: Double, minScale: Double, maxScale: Double ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:114`
- `public static func clampedScaleFrom0To1( number: Double, from min: Double, to max: Double ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:135`
- `public static func clampedScaleFrom0To100( number: Double, measureRange: ClosedRange<Double> ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:146`
- `public static func zScore( number: Double, mean: Double, standardDeviation: Double ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:168`
- `public static func sigmoid(number: Double) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:181`
- `public static func logarithmicScale( number: Double, minMeasure: Double, maxMeasure: Double, minScale: Double, maxScale: Double ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:208`
- `public static func minMaxNormalised(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:235`
- `public static func zScoreNormalised(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:262`
- `public static func tanh(number: Double) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:275`
- `public static func softsign(number: Double) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:282`
- `public static func arctanNormalised(number: Double) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:289`
- `public static func robustScale( number: Double, median: Double, interquartileRange: Double ) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:300`
- `public static func quantile(_ values: [Double], probability: Double) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:309`
- `public static func robustNormalised(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:319`
- `public static func winsorised( _ values: [Double], lowerQuantile: Double = 0.05, upperQuantile: Double = 0.95 ) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:335`
- `public static func winsorisedMinMaxNormalised( _ values: [Double], lowerQuantile: Double = 0.05, upperQuantile: Double = 0.95 ) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:347`
- `public static func rankNormalised(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:359`
- `public static func quantileNormalisedToUniform(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:370`
- `public static func quantileNormalisedToNormal(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:378`
- `public static func l1Normalised(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:392`
- `public static func l2Normalised(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:402`
- `public static func unitVector(_ values: [Double]) -> [Double] { l2Normalised(values) }`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:410`
- `public static func softmax(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:416`
- `public static func logSoftmax(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:428`
- `public static func maxAbsNormalised(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:438`
- `public static func decimalScaled(_ values: [Double]) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:448`
- `public static func boxCox(number: Double, lambda: Double) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:460`
- `public static func boxCoxNormalised(_ values: [Double], lambda: Double) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:468`
- `public static func yeoJohnson(number: Double, lambda: Double) -> Double`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:476`
- `public static func yeoJohnsonNormalised(_ values: [Double], lambda: Double) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:487`
- `public static func layerNormalised( _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0 ) -> [[Double]]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:502`
- `public static func batchNormalised( _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0 ) -> [[Double]]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:513`
- `public static func parallelMinMaxNormalised( _ values: [Double], workers: Int = 0 ) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:551`
- `public static func parallelZScoreNormalised( _ values: [Double], workers: Int = 0 ) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:599`
- `public static func parallelSigmoid( _ values: [Double], workers: Int = 0 ) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:684`
- `public static func parallelTanh(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:713`
- `public static func parallelSoftsign(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:716`
- `public static func parallelArctanNormalised(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:719`
- `public static func parallelRobustNormalised(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:725`
- `public static func parallelWinsorisedMinMaxNormalised( _ values: [Double], lowerQuantile: Double = 0.05, upperQuantile: Double = 0.95, workers: Int = 0 ) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:740`
- `public static func parallelL1Normalised(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:753`
- `public static func parallelL2Normalised(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:762`
- `public static func parallelMaxAbsNormalised(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:773`
- `public static func parallelDecimalScaled(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:779`
- `public static func parallelSoftmax(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:789`
- `public static func parallelLogSoftmax(_ values: [Double], workers: Int = 0) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:797`
- `public static func parallelBoxCoxNormalised( _ values: [Double], lambda: Double, workers: Int = 0 ) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:810`
- `public static func parallelYeoJohnsonNormalised( _ values: [Double], lambda: Double, workers: Int = 0 ) -> [Double]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:818`
- `public static func parallelLayerNormalised( _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0, workers: Int = 0 ) -> [[Double]]`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:830`
- `public static let parallelThreshold = 16_384`  
  `Sources/SwiftNormalisation/SwiftNormalisation.swift:847`
