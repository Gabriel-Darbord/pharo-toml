# Read a document

Use `TOMLReader parse:` for text and `TOMLReader parseUTF8:` for bytes.
For a file, use a binary stream to let the reader check the UTF-8 input.

```smalltalk
'settings.toml' asFileReference binaryReadStreamDo: [ :in |
    TOMLReader parseUTF8: in upToEnd ]
```

The result is a dictionary with string keys. Tables are dictionaries.
An array is an `Array`. An array of tables is an `OrderedCollection`.
Integers retain their full precision. Floats follow Pharo's `NumberParser`
exponent limit. Strings use LF for multiline line breaks.

| TOML value | Pharo value |
| --- | --- |
| Offset date-time | `DateAndTime` with the supplied offset |
| Local date-time | `TOMLLocalDateTime` with `date` and `time` accessors |
| Local date | `Date` |
| Local time | `Time` |

Omitted seconds are zero. The reader truncates fractions after nine digits.
It leaves local date-times without an offset.

A duplicate key or table signals `TOMLParseError`. Its `line` and `column`
count from one and point to the conflicting key segment. A leading byte-order
mark takes no column. `reason` is the message without the position. Invalid
UTF-8 has a position too. It counts the characters before the wrong byte.
