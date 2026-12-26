#!/bin/sh
# All checks of the package. `AIC` is the compiler, by default `aic` from the PATH.
set -eu
cd "$(dirname "$0")"
aic=${AIC:-aic}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "== fmt"
find src tests examples -name '*.aic' | sort | while read -r file; do
    "$aic" fmt --check "$file"
done

echo "== check"
"$aic" check .
for file in examples/*.aic tests/programs/*.aic; do
    "$aic" check "$file"
done

echo "== test"
# The tests use sockets of this computer. `aic test` refuses them without this variable.
AIC_TEST_NO_REAL_IO=0 "$aic" test .

echo "== examples and leaks"
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 1 \
    -subj /CN=localhost -addext subjectAltName=DNS:localhost \
    -keyout "$work/key.pem" -out "$work/cert.pem" 2>/dev/null
for file in examples/*.aic; do
    echo "$file"
    CERT="$work/cert.pem" KEY="$work/key.pem" "$aic" run "$file" --check-leaks
done
echo "tests/programs/leaks.aic (its handlers panic, and it says so)"
AIC_BACKTRACE=0 "$aic" run tests/programs/leaks.aic --check-leaks
echo "ok"
