# Choosing a reader

The comparison ran the three candidates in Pharo 13.1 (471805b689) over every TOML
input in the [1.1.0 manifest](https://github.com/toml-lang/toml-test/blob/96fd088448ec0f4d9f061c730ed7854399c46faf/tests/files-toml-1.1.0).
Each row covers 218 valid and 502 invalid documents.

| Parser | Valid parsed | Valid values matched | Invalid accepted | Invalid rejected | Unexpected errors on invalid input |
| --- | ---: | ---: | ---: | ---: | ---: |
| [DraagrenKirneh/TOML](https://github.com/DraagrenKirneh/TOML/tree/79b4ca9c40e7eefc7526e277ea0a55735af615ad) | 198 | 185 | 135 | 350 | 17 |
| [Egg](https://github.com/powerlang/egg/blob/d43865ca87c19332003b347058617844a752c01c/modules/TOML/TOMLParser.st) | 179 | 178 | 115 | 371 | 16 |
| [Pharo-Enhancements SmaCC](https://github.com/seandenigris/Pharo-Enhancements/tree/63f289547d994b62498ee5cdf5cfd5fca14cb38e/src/PharoEnhancements-GToolkit) | 172 | syntax tree only | 111 | 389 | 2 |

## Method

The comparison used a batch harness in a disposable image. The harness read each
fixture as bytes, applied Pharo's `utf8Decoded` and sent `parse:` to each
parser. For the two value readers the harness converted the returned values to tagged
JSON and checked them with the pinned suite's `Test.CompareJSON`. A successful
parse alone can hide a wrong type, offset, string or number. Invalid rejections
include UTF-8, parser, date, time and ordinary `Error` signals. The table counts
message, primitive, subscript and `ShouldNotImplement` failures separately.
Pharo's built-in UTF-8 decoding drops embedded byte-order marks, so the
candidate results include that limitation.

- The harness loaded the MIT-licensed FileTree baseline and used the standard
  `TomlReader`. It overwrites duplicate keys, merges local and offset
  date-times, and reverses the sign of negative offsets.
- The harness loaded the MIT-licensed Egg parser alone as Tonel, adapting
  `isAlphanumeric` to `isAlphaNumeric` and the read stream's `collection`
  to `contents`. It has no date or time production.
- The harness loaded the generated TOML classes and visitor from Pharo-Enhancements
  with [SmaCCRuntime](https://github.com/j-brant/SmaCC/tree/8df2dcf0643c9cc08c450a16c415e05ba79fb2a1/src/BaselineOfSmaCCRuntime).
  `PeTOMLParser` returns a document node. A value builder and table definition
  checks would still be needed. The repository uses MIT and the grammar
  carries an Apache 2.0 notice.

Each candidate accepted over a fifth of the invalid inputs. Correcting those
errors would require changes across token handling, values and table construction.
The new reader uses no candidate code. It tracks implicit parents,
dotted keys, explicit tables and table arrays separately while parsing. The
returned dictionaries contain only application data.
