# Edit a file

```smalltalk
| file document |
file := 'settings.toml' asFileReference.
document := TOMLDocument on: file.
document at: #('server' 'port') put: 9000.
document at: #('logging') put: (Dictionary new at: 'level' put: 'info'; yourself).
document remove: #('obsolete').
document writeTo: file
```

This example assumes the file contains a `server` table and an `obsolete`
key or table. `writeTo:` replaces the file contents. To work in memory, use
`fromString:` with `contents` or `fromUTF8:` with `utf8Contents`.

A path is a collection of keys. A dot inside a key is literal. With
`#('servers' 2 'port')` the index selects the second table in an array.
Use `at:` to read a copy. Send `at:put:` to add or replace a key or table
under an existing parent. Use `remove:` to remove it and its descendants.

Opening a document records the source ranges of the definitions. With no
edits the output is byte for byte identical, including a leading byte-order
mark, mixed line endings and the presence or absence of a final newline.
Changing a value replaces only its value range. A comment after the value
stays in place. Removing an assignment removes its line, including a comment
on that line. Separate comment lines and blank lines stay in the document.

New keys go at the start of their table. New sections go at the end of the
document. Each edit parses the result again to refresh the positions.
