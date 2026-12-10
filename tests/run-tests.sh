#!/usr/bin/env bash
# Exercise the composer against throwaway fragment trees.
set -u

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
build="$root/bin/ssh-config-build"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

failures=0

check() {
  label=$1
  expected=$2
  actual=$3
  if [ "$expected" = "$actual" ]; then
    printf 'ok   %s\n' "$label"
  else
    printf 'FAIL %s (expected %s, got %s)\n' "$label" "$expected" "$actual"
    failures=$((failures + 1))
  fi
}

make_tree() {
  dir=$1
  mkdir -p "$dir/fragments"
  cat >"$dir/fragments/10-bastion.conf" <<'BLOCK'
Host bastion
    HostName bastion.internal
    User ops
BLOCK
  cat >"$dir/fragments/20-work.conf" <<'BLOCK'
Host git.internal
    ProxyJump bastion
    User git
BLOCK
  cat >"$dir/fragments/_30-retired.conf" <<'BLOCK'
Host retired
    HostName retired.internal
BLOCK
  cat >"$dir/settings.toml" <<'BLOCK'
output = "build/ssh_config"
fragments = "fragments"
header = "test build"
BLOCK
}

tree="$work/good"
make_tree "$tree"
out="$tree/build/ssh_config"

"$build" -c "$tree/settings.toml" -f "$tree/fragments" -o "$out" >/dev/null 2>&1
check "build exit code" 0 "$?"
check "first host block" "Host bastion" "$(grep '^Host ' "$out" | head -n1)"
check "merged host count" 2 "$(grep -c '^Host ' "$out")"
check "fragment order" "10-bastion 20-work " \
  "$(grep '^# --- ' "$out" | sed 's/# --- //; s/ ---//' | tr '\n' ' ')"
check "header line" "# test build" "$(head -n1 "$out")"

rm -f "$out"
"$build" -c "$tree/settings.toml" -f "$tree/fragments" -o "$out" -n >/dev/null 2>&1
if [ -f "$out" ]; then
  check "dry run writes nothing" absent present
else
  check "dry run writes nothing" absent absent
fi

check "list order" "10-bastion 20-work " \
  "$("$build" -f "$tree/fragments" -l | tr '\n' ' ')"

"$build" -f "$tree/fragments" --check >/dev/null 2>&1
check "check passes" 0 "$?"

bad="$work/bad"
mkdir -p "$bad/fragments"
printf 'User lone\n' >"$bad/fragments/10-lone.conf"
"$build" -f "$bad/fragments" --check >/dev/null 2>&1
check "check fails" 3 "$?"

"$build" --nope >/dev/null 2>&1
check "unknown flag" 1 "$?"

"$build" -f "$work/absent" >/dev/null 2>&1
check "missing fragments" 2 "$?"

"$build" -c "$work/absent.toml" >/dev/null 2>&1
check "missing settings" 2 "$?"

if [ "$failures" -eq 0 ]; then
  printf 'all checks passed\n'
  exit 0
fi
printf '%d check(s) failed\n' "$failures"
exit 1
