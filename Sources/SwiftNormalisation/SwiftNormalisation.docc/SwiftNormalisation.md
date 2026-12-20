# ``SwiftNormalisation``

Normalisation methods for Swift: scaling, z-scores, robust and rank
transforms, softmax, fitted scalers, streaming statistics, and
memory-aware (in-place / chunked / fused / parallel) variants.

## Overview

Start with the decision table in the README, then
``ChoosingAMethod``. Contracts (degenerate ranges, NaN, infinities,
clamping) are documented per method and summarised in
`docs/AGENT-GUIDE.md` in the repository.

## Topics

### Essentials
- ``ChoosingAMethod``
- ``MemoryOrProcessing``
