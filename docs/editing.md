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
stays in place. When you put a table back, the editor compares each value
as TOML. An unchanged value keeps its original spelling, line breaks and
comments. Changing `1` to `1.0` changes the type, so the editor writes the
new value. Removing an assignment removes its line, including a comment
on that line. Separate comment lines and blank lines stay in the document.

New keys go at the start of their table. New sections go at the end of the
document or inside the selected parent table. One call to `at:put:` applies
all changes together. The editor parses the result once to refresh the
positions. It skips this step if nothing changed. If a value cannot be written, the error
includes its full path, such as `$.servers[2].port`.

The editor does not change the layout of the lines it keeps. Send
`formatAt:` after an edit to [format one table](formatting.md).

## Arrays of tables

For repeated `[[servers]]` sections, a path can end in a one-based index.
The following example assumes two servers.

```smalltalk
document at: #('servers' 2) put: (Dictionary new at: 'port' put: 9000; yourself).
document at: #('servers' 3) put: (Dictionary new at: 'port' put: 9001; yourself).
document remove: #('servers' 1).
```

The first edit replaces the second table. The next index appends a table.
Removing a table also removes its child sections. Later indices move down
by one. Replacing the whole collection matches tables by position. Existing
headers and comments on retained assignments stay in place.

A new nonempty collection of dictionaries becomes repeated sections.
Inside an inline table it stays inline. To change the length of an inline
array, replace its value at the key.
