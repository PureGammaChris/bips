#!/bin/bash

tmpdir=$(mktemp -d) || exit 1
trap 'rm -rf "$tmpdir"' EXIT

# Show preamble errors on failure without printing routine notes on success.
scripts/buildtable.pl >"$tmpdir/table.mediawiki" 2>"$tmpdir/build-errors" || {
    cat "$tmpdir/build-errors" >&2
    exit 1
}

# The README includes prose and known table differences. Only diff errors are fatal here.
status=0
diff README.mediawiki "$tmpdir/table.mediawiki" >"$tmpdir/table.diff" || status=$?
if [ "$status" -gt 1 ]; then
    exit "$status"
fi
sed -n '/^[<>] |/p' "$tmpdir/table.diff" >"$tmpdir/after.diff" || exit 1
diff -u scripts/diffcheck.expected "$tmpdir/after.diff" || exit 1
echo "README table matches expected table from BIP files"
