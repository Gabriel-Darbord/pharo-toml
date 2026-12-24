# Format a document

The formatter changes spaces, line breaks and trailing commas. It keeps
every key, value and comment, their spelling and their order. The style is
that of [Taplo 0.10.0](https://github.com/tamasfe/taplo/tree/20a9145169437bb1a5629577094f20c01e83369b).

```smalltalk
TOMLFormatter new format: 'ports=[ 80,443 ] # public'
```

```toml
ports = [80, 443] # public
```

| You have | Send | You get |
| --- | --- | --- |
| A string | `format:` | A string |
| UTF-8 bytes | `formatUTF8:` | UTF-8 bytes |
| A `TOMLDocument` | `format` or `formatAt:` | The changed document |
| Any of them, to look first | `preview:`, `previewUTF8:`, `previewDocument:at:` | A `TOMLFormatPreview` |

The formatter reads its own result again before it answers. If a key, a
value or a comment differs, it signals `TOMLFormatError`. Text that is not
valid TOML 1.1 signals [`TOMLParseError`](reading.md). It is never repaired.

## See the changes first

A preview changes nothing. It holds the selected range, the replacements in
source order and the result.

```smalltalk
| preview |
preview := TOMLFormatter new preview: 'port=80', String lf.
preview isClean.        "false"
preview replacements.   "an OrderedCollection((5 to: 5)->' = ')"
preview contents.       "the formatted text"
preview diffFor: 'settings.toml'
```

The last line answers a unified diff.

```diff
--- a/settings.toml
+++ b/settings.toml
@@ -1,1 +1,1 @@
-port=80
+port = 80
```

## Format only what you edited

Change a setting, then format its table. All other lines stay byte for byte
as they were.

```smalltalk
| document |
document := TOMLDocument fromString: '[server]
port=80
[client]
retry=1
' withUnixLineEndings.
document at: #('server' 'port') put: 8080.
document formatAt: #('server').
document contents
```

```toml
[server]
port = 8080
[client]
retry=1
```

- A path names a table, or one entry. For an array of tables, add the index:
  `#('servers' 2)`. An empty path selects the entries before the first header.
- A table is selected from the comments directly above its header to the
  line before the next header. Its child tables are not part of it.
- A table that exists only through dotted keys, such as `a` in `a.b = 1`, is
  selected from its first to its last entry.
- `preview:from:to:` selects an interval of characters. It grows to whole
  lines, and to all lines of a value.
- `range` answers the selection after it grew. `resultRange` answers the
  same part in the result.

Alignment needs the lines around the selection. They are read, but not
changed. So comments next to the selection can stay out of line.

With `trailing_newline=false`, blank lines at the end of the document are
removed together with the last line ending. This needs a selection that
includes the blank lines. Without them, the last lines stay as they are.

To insert, rename and delete, edit first and format last. Rename a key with
an insertion and a removal.

```smalltalk
| document |
document := TOMLDocument fromString: 'old=1
gone=2
' withUnixLineEndings.
document at: #('new') put: (document at: #('old')).
document remove: #('old').
document remove: #('gone').
document formatAt: #().
document contents   "new = 1"
```

A preview is for one text only. `apply:` refuses it when the document
changed since. `applyAll:` takes several previews of the same contents and
refuses them when they overlap.

```smalltalk
| document formatter first second |
document := TOMLDocument fromString: 'x=1
[a]
y=2
[b]
z=3
' withUnixLineEndings.
formatter := TOMLFormatter new.
first := formatter previewDocument: document at: #('a').
second := formatter previewDocument: document at: #('b').
document applyAll: { first. second }.
document contents.
document apply: first   "signals TOMLFormatError"
```

The editor itself does not format. `at:put:` and `remove:` still leave the
layout as [described for the editor](editing.md).

## Options

Set an option in Pharo, or as text with the name that Taplo uses.

```smalltalk
| formatter |
formatter := TOMLFormatter new.
formatter style columnWidth: 100; indentTables: true.
formatter style at: 'align_entries' put: 'true'.
formatter format: 'a=1', String lf, 'long=2'
```

| Option | Default | Effect |
| --- | --- | --- |
| `column_width` | 80 | An array is written on several lines when its line is longer. |
| `array_auto_expand` | true | Write long arrays on several lines. |
| `array_auto_collapse` | true | Write short arrays on one line, if they have no comment. |
| `array_trailing_comma` | true | End the last item of an array on several lines with a comma. |
| `inline_table_expand` | true | Let the arrays inside an inline table expand. |
| `compact_arrays` | true | Write `[1]` and not `[ 1 ]`. |
| `compact_inline_tables` | false | Write `{a = 1}` and not `{ a = 1 }`. |
| `compact_entries` | false | Write `a=1` and not `a = 1`. |
| `align_entries` | false | Align the equals signs of adjacent entries. |
| `align_comments` | true | Align the comments after adjacent entries or items. |
| `align_single_comments` | true | Do so also when only one line has a comment. |
| `indent_tables` | false | Indent child tables. |
| `indent_entries` | false | Indent the entries of a table. |
| `indent_string` | two spaces | Text of one level. Spaces and tabs only. |
| `allowed_blank_lines` | 2 | The largest number of blank lines in a row. |
| `trailing_newline` | true | End the document with a line ending. |
| `line_ending` | auto | `lf`, `crlf`, or `auto`: the first line ending outside a string. |
| `crlf` | | The Taplo name: `true` is `crlf`, `false` is `lf`. |

Taplo can also sort. This formatter cannot: setting `reorder_keys`,
`reorder_arrays` or `reorder_inline_tables` to true signals a
`TOMLFormatError`.

The width counts Unicode code points. A tab counts as one, a carriage
return as none. A key, a string or a number is never cut, so a line can stay
longer than the width.

Line endings, spaces and tabs inside a multiline string never change. A
leading byte order mark stays.

TOML 1.1 allows line breaks and comments inside an inline table. A comment
keeps the table on several lines. Without a comment, an inline table that
already has line breaks keeps them when `array_auto_collapse` is off or when
its line is too long. The formatter never adds the first line break.

## Differences from Taplo

- Taplo writes LF by default. This formatter follows the document.
- Taplo removes a comment in `a=[1 # one`, `, # two`, `2]`. Here both
  comments stay. TOML allows a comment before and after the comma.
- Taplo reads a comma and digits after a time as a fraction. So it keeps
  `[07:32:00,1]` as one value and refuses `[07:32:00,1979-05-27]`. In TOML
  only a point starts a fraction, and both arrays have two items.
- Taplo refuses line breaks and comments in inline tables, which TOML 1.1
  allows, and a leading byte order mark.
- When an array has blank lines on both sides of a comma, Taplo adds them
  up. This formatter keeps the larger number, so a second format changes
  nothing.
- With `allowed_blank_lines=0`, entries that were separated by blank lines
  are aligned together at once. Taplo does this only in the second format.
- Spaces at the end of a comment belong to the comment and stay.
- There is no `taplo.toml`, no rules for single files and no
  `# taplo:` comment.

## Use the command

Load the group `Command`. It adds `toml-format` to the image.

```sh
pharo Pharo.image eval --save "Metacello new
    baseline: 'TOML';
    repository: 'github://Gabriel-Darbord/pharo-toml:main/src';
    load: 'Command'"

pharo Pharo.image toml-format --check settings.toml other.toml
pharo Pharo.image toml-format --diff settings.toml
pharo Pharo.image toml-format --write --option column_width=100 settings.toml
pharo Pharo.image toml-format - < settings.toml
```

On Pharo 13, write `clap toml-format` in place of `toml-format`.

`--check` names each file that must change, `--diff` also prints the diff.
Only `--write` changes files. Without one of them, the command prints one
formatted document. `-` is the standard input. `--` ends the options.

| Status | Meaning |
| ---: | --- |
| 0 | Nothing to change, or the change was written. |
| 1 | The command could not run: a wrong option, a file it cannot read or refuses to write. |
| 2 | A document is not valid TOML. |
| 3 | A layout must change. |

When several apply, the lowest one above zero is the status. Every message
goes to the standard error, with the file, the line and the column.

```
settings.toml:3:5: the layout must change here
other.toml:7:1: Duplicate key port
```

`--write` first reads and checks all files. If one of them is wrong, it
writes none. It refuses symbolic links, files with other hard links, files
that are not regular and files that you cannot write. It also refuses a file
in a directory that you cannot write. Two paths to the same file count as one
file, and the messages use the first path. Then it writes the new
contents to temporary files in the same directories, with the same
permissions, and checks that nobody changed the files meanwhile. At last it
renames them one after the other. After a failure it removes its temporary
files. Three limits remain:

- If a rename fails, the files before it are already changed.
- Another program can still write in the short time between the last check
  and the rename.
- The new file belongs to the user who runs the command. Access control
  lists and extended attributes are not copied. Writing needs macOS or Linux.

## Check the style in CI

This GitHub Actions job fails when a TOML file is invalid or has another
layout. It writes no file of the repository.

```yaml
jobs:
  toml:
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@v7
      - name: Load the formatter
        run: |
          mkdir "$RUNNER_TEMP/pharo" && cd "$RUNNER_TEMP/pharo"
          curl -fsSL https://get.pharo.org/64/140+vm | bash
          ./pharo Pharo.image eval --save "Metacello new
            baseline: 'TOML';
            repository: 'github://Gabriel-Darbord/pharo-toml:main/src';
            load: 'Command'"
      - name: Check TOML files
        run: |
          mapfile -d '' files < <(git ls-files -z '*.toml')
          "$RUNNER_TEMP/pharo/pharo" "$RUNNER_TEMP/pharo/Pharo.image" toml-format --diff "${files[@]}"
```

Replace `main` with a commit to always get the same formatter.
