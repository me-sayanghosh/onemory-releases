#!/bin/sh
# Downloads files of a release into the folder "files" and checks their sums. Used by .github/workflows/try.yml.
#   TAG=v0.1.0 sh tests/get.sh Onemory.dmg ...      without a TAG, the newest release
# Tells the workflow there=yes when all of them are there. A file that the release does not have is named, and its test
# is skipped.
set -eu
there=yes
names=$(gh release view ${TAG:+"$TAG"} --json assets --jq '.assets[].name' | tr -d '\r')
mkdir -p files
for file in "$@"; do
  if ! printf '%s\n' "$names" | grep -qxF "$file"; then
    echo "::notice title=Skipped::This release has no $file, so this test is skipped."
    there=no
    continue
  fi
  gh release download ${TAG:+"$TAG"} --clobber --dir files --pattern "$file" --pattern SHA256SUMS
  # The line of this very file, so that a file missing from the list is not passed over.
  if ! tr -d '\r' < files/SHA256SUMS | grep -E "^[0-9a-f]{64} [ *]$(printf '%s' "$file" | sed 's/\./\\./g')\$" > files/one; then
    echo "::error::SHA256SUMS does not list $file"
    exit 1
  fi
  (cd files && if command -v sha256sum >/dev/null; then sha256sum -c one; else shasum -a 256 -c one; fi)
  rm files/one
done
echo "there=$there" >> "${GITHUB_OUTPUT:-/dev/stdout}"
