# TOML for Pharo

[![Pharo 13-15](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-toml/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-toml/actions/workflows/ci.yml)

Read and write [TOML 1.1](https://toml.io/en/v1.1.0) in Pharo. Edit a
configuration file while keeping the comments, blank lines and order of
the other entries. Format a file, or only the table you edited, and check
the style in CI.

## Load

```smalltalk
Metacello new
    baseline: 'TOML';
    repository: 'github://Gabriel-Darbord/pharo-toml:main/src';
    load
```

## Read

```smalltalk
| settings |
settings := TOMLReader parse: '[server]', String lf, 'port = 8080'.
(settings at: 'server') at: 'port'   "8080"
```

## Write

```smalltalk
TOMLWriter write: (Dictionary new at: 'port' put: 8080; yourself)
```

## Edit

```smalltalk
| document |
document := TOMLDocument fromString: 'port = 8080  # local'.
document at: #('port') put: 9000.
document contents   "port = 9000  # local"
```

## Format

```smalltalk
| document |
document := TOMLDocument fromString: '[server]', String lf, 'ports=[ 80,443 ] # public'.
document formatAt: #('server').
document contents   "ports = [80, 443] # public, below its header"
```

The [formatting guide](docs/formatting.md) also shows previews, options and
the `toml-format` command.

## Limits

The writer chooses a layout for new documents. Use the editor to keep
existing formatting. It edits keys and tables and has no separate command
for moving comments. The formatter never sorts keys or values. Times have
nanosecond precision. Pharo's `Time` cannot represent leap seconds.

## Documentation

- [Read values and handle errors](docs/reading.md)
- [Write a dictionary](docs/writing.md)
- [Edit a file](docs/editing.md)
- [Format a file and check the style in CI](docs/formatting.md)
- [Run the tests and toml-test](docs/testing.md)
- [Performance and nesting depth](docs/performance.md)
- [Comparison of existing parsers](docs/comparison.md)
- [Changelog](CHANGELOG.md) and [MIT licence](LICENSE)
