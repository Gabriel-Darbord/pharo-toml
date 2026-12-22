# Write a dictionary

`TOMLWriter write:` returns text with LF line endings. The root must be a
dictionary. Each table lists its values first, then its child tables. The
writer sorts keys within each group. It quotes keys only when required.

```smalltalk
| servers |
servers := OrderedCollection new.
servers add: (Dictionary new at: 'port' put: 8080; yourself).
servers add: (Dictionary new at: 'port' put: 8081; yourself).
TOMLWriter write: (Dictionary new at: 'server' put: servers; yourself)
```

This produces an array of tables.

```toml
[[server]]
port = 8080

[[server]]
port = 8081
```

The writer visits collections in their iteration order. A nonempty
collection of dictionaries becomes an array of tables. Empty collections
become `[]`. A table inside a mixed array stays inline.

The writer accepts the [types returned by the reader](reading.md).
It signals `TOMLWriteError` for unsupported values such as `nil`, cycles
and non-string keys. The message gives the path from the root `$`.
Collection indices start at one. Two keys may share the same collection.
