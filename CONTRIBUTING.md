# Contributing Guidelines

## Check links and the BIP index

Run these checks from the repository root with Bash, Perl and GNU coreutils
installed.

```bash
scripts/link-format-chk.sh
scripts/diffcheck.sh
```

The first command checks Markdown and MediaWiki link syntax. The second
builds the index from numbered BIP files and compares it with the table in
`README.mediawiki`, allowing for the differences in `scripts/diffcheck.expected`.
To inspect the generated table and any notes, run `scripts/buildtable.pl`.
When converting a BIP to Markdown, remove the old MediaWiki file in the
same change so that only one file has that number.

If you change the scripts, run their regression tests as well.

```bash
scripts/test-link-format.sh
scripts/test-table-checks.sh
```

## Typos

Among other tasks, the CI verifies that changes do not contain common typos.
This check is done using [`typos`](https://github.com/crate-ci/typos).
To run this task locally, install [`typos`](https://github.com/crate-ci/typos)
and then run in the root directory:

```bash
typos
```
