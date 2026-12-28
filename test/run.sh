#!/bin/bash
# Runs the logic tests with Node 23 or later. Node wants file extensions in imports and ArkTS does not take them.
set -e; cd "$(dirname "$0")/.."; w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
mkdir -p "$w/entry/src/main/ets"; cp -r test "$w/"; cp -r entry/src/main/ets/logic "$w/entry/src/main/ets/"
sed -i -E "s#from '(\./[A-Za-z]+)'#from '\1.ts'#" "$w"/entry/src/main/ets/logic/*.ts
echo '{"type":"module"}' > "$w/package.json"
node --experimental-strip-types --no-warnings --test "$w/test/logic.test.ts"
