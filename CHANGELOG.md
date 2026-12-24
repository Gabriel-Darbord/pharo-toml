# Changelog

## Unreleased

- Read TOML 1.1 and report the position of duplicate definitions.
- Write dictionaries and collections as TOML.
- Edit keys and tables while preserving the surrounding source.
- Append, replace and remove individual sections in an array of tables.
- Keep unchanged values and comments intact when putting a table back.
- Apply all changes in a table or array of tables in one pass.
- Report the full document path when an edit contains an unsupported value.
- Format a document, a table or an interval in the style of Taplo 0.10.0,
  without a change to values, comments or their order.
- Preview a format as replacements or as a unified diff.
- Check, compare and write files with the `toml-format` command.
- Give invalid UTF-8 a line and a column, and `TOMLParseError` a `reason`.
- Check reading, writing and document edits against the pinned TOML suite.
