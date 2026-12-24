# Run the checks

From the checkout run the following command with Bash, Git, curl, unzip,
Go with toolchain downloads enabled and a Pharo 13 VM named `pharo` on PATH.

```sh
./scripts/check
```

Set `PHARO_VM` to the VM executable if needed. Set `PHARO_VERSION` to
the matching major version for a different VM. The command downloads a
fresh image, loads the `Tests` group from the local Tonel source and runs
SUnit. Use `./scripts/check --unit` for this part alone.

The full check also builds [toml-test at 96fd088](https://github.com/toml-lang/toml-test/tree/96fd088448ec0f4d9f061c730ed7854399c46faf)
in a temporary checkout with its [MIT licence](https://github.com/toml-lang/toml-test/blob/96fd088448ec0f4d9f061c730ed7854399c46faf/LICENSE).
It compares the file list to the 1.1.0 manifest. For every valid file the
editor must preserve all bytes, then insert exactly one new line. The
suite checks the decoder and encoder through its tagged JSON protocol.
Only a parser rejection gets the expected error status. The command removes
the image and checkout on exit.

Use `./scripts/check --documents` to stop before this last suite. It starts
an image for each document and takes most of the time.

## The formatter

SUnit holds the 35 formatter tests of [Taplo 0.10.0](https://github.com/tamasfe/taplo/blob/20a9145169437bb1a5629577094f20c01e83369b/crates/taplo/src/tests/formatter.rs)
with their inputs, options and results ([MIT licence](../licenses/taplo.txt)).
33 tests compare the result byte for byte. Two tests of Taplo sort values.
Here they show that the option is refused and that the order stays.

The full check then runs these steps:

1. `examples.st` runs the examples of the [formatting guide](formatting.md).
2. `taplo-fixtures.st` compares the 35 tests with the pinned Taplo source.
3. `format-cases.st` formats every valid document of toml-test twice. It
   checks that every invalid document is refused with a position. It also
   edits 5,000 random documents and formats a table, an interval or the whole
   text, half of them with random options. `FORMAT_CHANGES` sets another
   number. A seed always gives the same document.
4. `format-check.go` compares the documents before and after. It uses no code
   of the formatter: the values come from [BurntSushi/toml](https://github.com/BurntSushi/toml)
   at the version that toml-test pins, tokens and comments from its own
   lexer. It checks the values, the expected JSON of toml-test, the order and
   spelling of all tokens, the text and place of each comment, the bytes
   outside the selection and the second format. It first damages a document
   in several ways and checks that it finds each damage.
5. `command-check` runs `toml-format` on the manifests of Taplo and on the
   invalid documents of toml-test. It checks each exit status, the diff, the
   permissions and that a refused write changes nothing.

BurntSushi/toml 1.6.0 reads `a = [[{"" = 2}]]` as `a = [{"" = 2}]`. So two
valid documents, `key/empty-04` and `key/empty-05`, never give the expected
JSON with it, formatted or not. The other comparisons still cover them.

To write the 35 tests again, evaluate this in an image with the `Tests`
group. Give it `formatter.rs` from the pinned commit. Then export the package
`TOML-Tests`.

```smalltalk
(TOMLTaploFixtures on: 'formatter.rs' asFileReference contents) compile
```

## CI

Linux CI runs the full check on Pharo 14 and `--documents` on Pharo 13. The
optional workflow runs the full check on development Pharo 15. The required
check is **All jobs passed**.
