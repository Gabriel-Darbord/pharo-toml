# TOML for Pharo

[![Pharo 13-15](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/toml-pharo/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/toml-pharo/actions/workflows/ci.yml)

Read and write [TOML 1.1](https://toml.io/en/v1.1.0) in Pharo. Edit a
configuration file while keeping the comments, blank lines and order of
the other entries.

## Load

```smalltalk
Metacello new
    baseline: 'TOML';
    repository: 'github://Gabriel-Darbord/toml-pharo:main/src';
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

## Limits

The writer chooses a layout for new documents. Use the editor to keep
existing formatting. It edits keys and tables and has no separate command
for moving comments. Times have nanosecond precision. Pharo's `Time`
cannot represent leap seconds.

## Documentation

- [Read values and handle errors](docs/reading.md)
- [Write a dictionary](docs/writing.md)
- [Edit a file](docs/editing.md)
- [Run the tests and toml-test](docs/testing.md)
- [Performance and nesting depth](docs/performance.md)
- [Comparison of existing parsers](docs/comparison.md)
- [Changelog](CHANGELOG.md) and [MIT licence](LICENSE)
