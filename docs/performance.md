# Performance and nesting depth

Run `./scripts/check --benchmark` with the [test prerequisites](testing.md).
The script builds the inputs in memory. It warms up the reader eight times
and reports the median of seven parses. The timings exclude file access,
image startup and input generation.

The following measurements used a fresh 64-bit Pharo 13 image for each
implementation. They compare the first reader at `d407f9e` with the reader
after the integer parsing change. They are observations, not time limits.

| Input | First reader | Updated reader |
| --- | ---: | ---: |
| 50,000 integer assignments, 827,788 characters | 89.34 ms | 62.90 ms |
| An integer inside 2,000 arrays, 4,005 characters | 0.50 ms | 0.51 ms |

A MessageTally profile of the large input showed that the reader built
a string for each integer and parsed it again. The reader now accumulates
the digits directly. The share of samples in number reading fell from
36% to 18%. The nested input completed without a stack overflow. A test
also writes that value and checks the innermost integer. Deeper inputs
are limited by the resources of the image.
