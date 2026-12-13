#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$RUNNER_TEMP"
bundle="Brick-$BRICK_CODE.aab"
archive="Brick-$BRICK_CODE.zip"
test -s "$bundle"
test ! -e "$archive"
if (( ${#BRICK_DOWNLOAD_PASSWORD} < 16 )); then
  echo "::error::Use a separate download password with at least 16 characters."
  exit 1
fi
# GitHub's public artifact store receives only this AES-encrypted ZIP.
seven=$(command -v 7z || command -v 7zz)
"$seven" a -tzip -mem=AES256 -mx=0 "-p$BRICK_DOWNLOAD_PASSWORD" "$archive" "$bundle" >/dev/null
"$seven" t "-p$BRICK_DOWNLOAD_PASSWORD" "$archive" >/dev/null
python3 - "$bundle" "$archive" <<'PY'
import sys
import zipfile
with zipfile.ZipFile(sys.argv[2]) as archive:
    info, = archive.infolist()
    if info.filename != sys.argv[1] or not (info.flag_bits & 1) or info.compress_type != 99:
        raise SystemExit("::error::Refusing to upload a ZIP without AES encryption.")
PY
echo "archive=$RUNNER_TEMP/$archive" >> "$GITHUB_OUTPUT"
