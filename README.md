# TOML for Pharo

Read [TOML 1.1](https://toml.io/en/v1.1.0) in Pharo 13 and later.

## Load

Replace the path with the absolute path to this checkout's `src` directory.
The default group includes the reader and its SUnit tests.

```smalltalk
Metacello new
    baseline: 'TOML';
    repository: 'tonel:///absolute/path/to/TOML/src';
    load
```

## Read a document

```smalltalk
| config |
config := TOMLReader parse: (String lf join: #(
    '[server]'
    'port = 8080'
    'opens = 08:30' )).
(config at: 'server') at: 'port'   "8080"
```

Use `TOMLReader parseUTF8:` for a byte array, particularly when reading a file
that may contain invalid UTF-8. Text input accepts LF and CRLF. Tables are
dictionaries with string keys. Arrays are `Array` instances and arrays of
tables are `OrderedCollection` instances.

| TOML value | Pharo value |
| --- | --- |
| Offset date-time | `DateAndTime` with the supplied offset |
| Local date-time | `TOMLLocalDateTime` with `date` and `time` accessors |
| Local date | `Date` |
| Local time | `Time` |

A duplicate key or table signals `TOMLParseError`. Its `line` and `column`
count from one and point to the conflicting key segment.

## Limits

There is no writer or comment-preserving editor. Multiline strings use LF.
Fractional seconds are truncated to nanoseconds. Pharo's `Time` cannot
represent leap seconds. Floats use Pharo's `NumberParser` exponent limit.

## Check the reader

Run this from the checkout with a Pharo 13 VM named `pharo` on PATH,
Bash, Git, curl, unzip and Go with toolchain downloads enabled.

```sh
./scripts/check
```

Set `PHARO_VM` to the VM executable if needed. Set `PHARO_VERSION` to the
matching major version for a different VM, for example `14` or `15`.
The command downloads a fresh image, loads the local baseline, runs
`TOML-Tests`, and builds [toml-test at 96fd088](https://github.com/toml-lang/toml-test/tree/96fd088448ec0f4d9f061c730ed7854399c46faf).
It checks the file list against `files-toml-1.1.0` and runs the Pharo
decoder on all 218 valid and 502 invalid inputs. It removes the temporary
image on exit.

See [the parser comparison](COMPARISON.md) for the measurements behind the implementation.
