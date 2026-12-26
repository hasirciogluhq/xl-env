#!/usr/bin/env bash
# What CI runs: the tests at -O0, -O2 and -O3, and a program that depends on the package (test/consumer), which is run. Only
# failures and one summary line per part are printed. `XL_STD=<dir>` uses another standard library.
# `test/run.sh FILE ...` runs the tests of those files only.
set -u
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
std=()
[ -n "${XL_STD:-}" ] && std=("--std=$XL_STD")

xl pkg install || exit 1

# test/run.sh FILE ...: the tests of these files alone, with all their output.
if [ "$#" -gt 0 ]; then
  xl test ${std[@]+"${std[@]}"} "$@"
  exit
fi

fail=0
# part NAME COMMAND...: runs the command and prints its summary, or what went wrong
part() {
  local name=$1
  shift
  if "$@" >"$work/log" 2>&1; then
    echo "ok   $name $(grep -E "passed|^Tests|^consumer" "$work/log" | tr -s ' ' | tr '\n' ' ')"
  else
    echo "FAIL $name"
    grep -m 40 -E "^(error|warning)|-->|<=======|panic|assert| FAIL|✗|x " "$work/log" || tail -n 40 "$work/log"
    fail=1
  fi
}

for opt in O0 O2 O3; do part "test-$opt" xl test -j 2 "-$opt" ${std[@]+"${std[@]}"}; done

# A program that depends on the package, built as xl builds it for a user: the package is a module of its own, without
# the test code.
src=$PWD/src
if command -v cygpath >/dev/null; then src=$(cygpath -m "$src"); fi
consumer() {
  xl build test/consumer/main.xl ${std[@]+"${std[@]}"} -M "github.com/hasirciogluhq/xl-env=$src" -o "$work/consumer.exe" && "$work/consumer.exe"
}
part consumer consumer

exit $fail
