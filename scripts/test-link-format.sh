#!/usr/bin/env bash
set -euo pipefail

checker=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/link-format-chk.sh
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT
cd "$tmpdir"

expect_failure() {
    if "$checker" >stdout 2>stderr; then
        echo "Link check missed $1" >&2
        exit 1
    fi
}

# Both formats must still accept valid links and diagnose a malformed one.
doc=$'draft\nwith spaces.md'
echo '[Example](https://example.org)' >"$doc"
echo '[https://example.org Example]' >draft.mediawiki
"$checker"
echo '[https://example.org Example]' >"$doc"
expect_failure "a malformed link in a multiline path"
grep -Fq 'Markdown format' stderr
rm "$doc"
echo '[Example](https://example.org)' >draft.mediawiki
expect_failure "a malformed MediaWiki link"
grep -Fq 'Mediawiki format' stderr

# Relative BIP links must use the syntax of the containing document.
for target in ./bip-0003.md ../../bip-0003.md; do
    echo "[BIP 3]($target)" >"$doc"
    echo "[[$target|BIP 3]]" >draft.mediawiki
    "$checker"
    cp draft.mediawiki "$doc"
    expect_failure "a MediaWiki link to $target in Markdown"
    grep -Fq 'Markdown format' stderr
done
rm "$doc"

# Simulate tool failures deterministically, including when running as root.
echo 'Plain text' >draft.mediawiki
mkdir bin
export PATH="$tmpdir/bin:$PATH"
for tool in grep find sort; do
    printf '#!/bin/sh\nexit 2\n' >"bin/$tool"
    chmod +x "bin/$tool"
    expect_failure "a $tool error"
    rm "bin/$tool"
done
"$checker"
echo 'Link format regression checks passed'
