#!/bin/sh
# All checks of the package. `LIYANA` is the compiler, by default `liyana` from the PATH.
set -eu
cd "$(dirname "$0")"
liyana=${LIYANA:-liyana}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "== fmt"
find src tests examples -name '*.liy' | sort | while read -r file; do
    "$liyana" fmt --check "$file"
done

echo "== check"
"$liyana" check .
for file in examples/*.liy tests/programs/*.liy; do
    "$liyana" check "$file"
done

echo "== test"
# The tests use sockets of this computer. `liyana test` refuses them without this variable.
LIYANA_TEST_NO_REAL_IO=0 "$liyana" test .

echo "== examples and leaks"
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 1 \
    -subj /CN=localhost -addext subjectAltName=DNS:localhost \
    -keyout "$work/key.pem" -out "$work/cert.pem" 2>/dev/null
for file in examples/*.liy; do
    echo "$file"
    CERT="$work/cert.pem" KEY="$work/key.pem" "$liyana" run "$file" --check-leaks
done
echo "tests/programs/leaks.liy (its handlers panic, and it says so)"
LIYANA_BACKTRACE=0 "$liyana" run tests/programs/leaks.liy --check-leaks
echo "ok"
