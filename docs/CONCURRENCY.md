# Concurrency audit (Swift 6)

- All public value types are `Sendable`: scalers
  (`MinMaxScaler`, `StandardScaler`, `RobustScaler`, `MaxAbsScaler`,
  `QuantileScaler`), `OnlineStatistics`, `ExponentialMovingAverage`,
  `StreamingQuantile`, `StreamingNormaliser`, and the option enums
  (`NaNPolicy`, `Dispersion`, `Execution`, `MemoryStrategy`).
- `ChunkedTransformer` is deliberately **not** `Sendable`: it owns a
  mutable reusable buffer and its returned slices alias that buffer.
  Use one per task.
- `Normalisation` is a caseless enum of pure static functions; the
  parallel variants use `DispatchQueue.concurrentPerform` over
  disjoint chunks and are safe to call from any task.
- Verified: `swift build -Xswiftc -strict-concurrency=complete`
  with Swift 6.2 (see PR test proof); a detached-task test crosses
  a fitted scaler between tasks.
