# Changelog

## Unreleased

- Read TOML 1.1 and report the position of duplicate definitions.
- Write dictionaries and collections as TOML.
- Edit keys and tables while preserving the surrounding source.
- Append, replace and remove individual sections in an array of tables.
- Keep unchanged values and comments intact when putting a table back.
- Apply all changes in a table or array of tables in one pass.
- Report the full document path when an edit contains an unsupported value.
- Check reading, writing and document edits against the pinned TOML suite.
