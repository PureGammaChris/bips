#!/bin/bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT
cd "$tmpdir"

mkdir scripts
cp "$script_dir/buildtable.pl" "$script_dir/diffcheck.sh" scripts/
export LC_ALL=C POSIXLY_CORRECT=1

expect_failure() {
    local diagnostic=$1
    shift
    if "$@" >stdout 2>stderr; then
        printf 'Expected failure from %s for %s\n' "$1" "$diagnostic" >&2
        exit 1
    fi
    if ! grep -Fq -- "$diagnostic" stdout stderr; then
        printf 'Expected diagnostic or diff containing %s\n' "$diagnostic" >&2
        cat stdout stderr >&2
        exit 1
    fi
}

check_preamble() {
    local filename=$1 opening=$2 closing=$3
    {
        printf '%s\n' "$opening"
        cat <<'EOF'
  BIP: 9001
  Title: Documentation example
  Authors: Example Author <author@example.invalid>
  Status: Draft
  Type: Informational
  Assigned: 2026-01-01
  License: MIT
EOF
    } >"$filename"
    expect_failure "No closing $closing in $filename" scripts/buildtable.pl
    expect_failure "No closing $closing in $filename" scripts/diffcheck.sh
    printf '%s\n' "$closing" >>"$filename"
    scripts/buildtable.pl >table.mediawiki
    grep -Fxq "| [[$filename|9001]]" table.mediawiki

    # BIP 3 limits titles to 50 characters, including multibyte text.
    local title
    title=$(printf 'é%.0s' {1..50})
    cp "$filename" original
    sed "s/Documentation example/$title/" original >"$filename"
    scripts/buildtable.pl >title-table
    grep -Fxq "| $title" title-table
    sed "s/Documentation example/${title}x/" original >"$filename"
    expect_failure "$filename has too-long Title (51 > 50 char max)" scripts/buildtable.pl
    sed "s/Documentation example/$(printf '\377')/" original >"$filename"
    expect_failure "Invalid UTF-8 in Title in $filename" scripts/buildtable.pl
    mv original "$filename"
}

check_preamble bip-9001.mediawiki '<pre>' '</pre>'
mv bip-9001.mediawiki saved.mediawiki
check_preamble bip-9001.md '```' '```'

# Neither format should silently hide the other during a conversion.
mv saved.mediawiki bip-9001.mediawiki
expect_failure 'Found both bip-9001.md and bip-9001.mediawiki' scripts/buildtable.pl
rm bip-9001.mediawiki

cp table.mediawiki README.mediawiki
: >scripts/diffcheck.expected
scripts/diffcheck.sh

sed 's/Documentation example/Stale documentation example/' table.mediawiki >README.mediawiki
expect_failure 'Stale documentation example' scripts/diffcheck.sh

rm scripts/diffcheck.expected
expect_failure 'scripts/diffcheck.expected' scripts/diffcheck.sh

: >scripts/diffcheck.expected
rm README.mediawiki
expect_failure 'README.mediawiki' scripts/diffcheck.sh

echo 'BIP table regression checks passed'
