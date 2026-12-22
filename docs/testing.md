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

Linux CI runs the full check on Pharo 14 and SUnit on Pharo 13. The
optional workflow runs the full check on development Pharo 15. The required
check is **All jobs passed**.
