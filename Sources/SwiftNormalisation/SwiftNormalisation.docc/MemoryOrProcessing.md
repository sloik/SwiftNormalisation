# Memory or processing?

Allocating variants preserve the input and cost 8 extra bytes/element
(`Double`). In-place variants cost 0. Streaming/chunked variants use
constant memory. `Float` halves traffic. Fused variants do two steps
in one pass. Parallel variants help until memory bandwidth saturates
(see `docs/BENCHMARKS.md` for measured numbers).
