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

## Putting a table back

The editor used to copy the document for each table and parse it again
for each key. A profile of an edit to 250 tables at `6757046` put every
sample inside the parser. The editor now collects changes against the
original text. It sorts the changed ranges, writes the result in one pass
and rebuilds the index once. It skips both steps for an unchanged table.

These Pharo 13 measurements time only `at:put:`. Each run changes one
value in a copy of the table or collection. Each row gives the median of
three runs after one warm-up.

| Input | At `6757046` | With batched edits |
| --- | ---: | ---: |
| 200 keys | 73.87 ms | 0.47 ms |
| 400 keys | 296.29 ms | 0.93 ms |
| 800 keys | 1081.03 ms | 1.74 ms |
| 100 tables with two keys each | 165.36 ms | 0.54 ms |
| 200 tables with two keys each | 658.75 ms | 1.05 ms |
| 400 tables with two keys each | 2672.33 ms | 2.10 ms |

Run this in a Playground to get both series in microseconds.

```smalltalk
| measure |
measure := [ :count :repeated |
    | source runs |
    source := String streamContents: [ :out |
        repeated ifFalse: [ out nextPutAll: '[s]'; lf ].
        1 to: count do: [ :i |
            repeated
                ifTrue: [ out nextPutAll: '[[s]]'; lf; nextPutAll: 'x=1'; lf; nextPutAll: 'y=2' ]
                ifFalse: [ out nextPut: $k; print: i; nextPutAll: '=1' ].
            out lf ] ].
    runs := (1 to: 4) collect: [ :iteration |
        | doc table start |
        doc := TOMLDocument fromString: source.
        table := doc at: #(s).
        repeated
            ifTrue: [ table last at: 'x' put: 3 ]
            ifFalse: [ table at: 'k1' put: 3 ].
        start := Time microsecondClockValue.
        doc at: #(s) put: table.
        Time microsecondClockValue - start ].
    runs allButFirst sorted second ].
{ #(200 400 800) collect: [ :n | measure value: n value: false ].
  #(100 200 400) collect: [ :n | measure value: n value: true ] }
```

## Formatting

`./scripts/check --benchmark` also measures previews. Every input comes in
three sizes, so a cost that grows faster than the input is visible. A
preview reads the document, computes the replacements, then reads the result
again and compares both. These two readings take about three quarters of
the time. The table gives one run on Pharo 14 for the largest size.

| Input | Characters | Time | Allocated per character |
| --- | ---: | ---: | ---: |
| Manifest with 4,000 tables | 326,934 | 142 ms | 255 bytes |
| One array of 20,000 items on one line | 108,899 | 49 ms | 179 bytes |
| One string of 400,000 characters | 400,005 | 33 ms | 11 bytes |
| 20,000 adjacent comments | 140,004 | 24 ms | 73 bytes |
| An array of 20,000 items with a comment each | 200,006 | 60 ms | 119 bytes |
| One group of 20,000 entries with a comment each | 248,894 | 149 ms | 261 bytes |
| One selected table of the same manifest | 326,934 | 84 ms | 187 bytes |

The time grows with the size of the input, so the formatter does not read
the rest of a group again for each entry. The largest inputs also pay for
more garbage collection. A selection saves the layout of the other tables.
It still reads the whole document, because only this shows that the result
is valid and that no value changed.

Nested arrays are different because their result is large. Each level that
does not fit in the line width gets its own lines and more indentation.

| Nested arrays | Characters after formatting | Time |
| ---: | ---: | ---: |
| 500 | 502,506 | 11 ms |
| 1,000 | 2,005,006 | 37 ms |
| 2,000 | 8,010,006 | 280 ms |

With a `column_width` that keeps the arrays on one line, 4,000 levels take
11 ms.
