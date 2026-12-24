#!/bin/bash
set -euo pipefail
shopt -s nullglob
packages=("${1:?output directory}"/*.deb)
((${#packages[@]})) || { echo 'No packages produced'; exit 1; }
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
for p in "${packages[@]}"; do
  echo "=== $p ==="; sha256sum "$p"; dpkg-deb -f "$p" Package Version Architecture Depends
  arch=$(dpkg-deb -f "$p" Architecture)
  [[ $arch == aarch64 || $arch == all ]] || { echo "Wrong architecture: $arch"; exit 1; }
  dpkg-deb -x "$p" "$work"
done
runtime="$work/data/data/com.termux/files/usr/opt/hangover-wine"
test -x "$runtime/bin/wine"
readelf -h "$runtime/bin/wine" | grep -E 'Class:|Machine:'
readelf -h "$runtime/bin/wine" | grep -q AArch64
readelf -l "$runtime/bin/wine" | grep -E 'interpreter' | tee "$work/interpreter.txt"
grep -q '/system/bin/linker64' "$work/interpreter.txt"
for f in libarm64ecfex libwow64fex wowbox64; do
  dll="$runtime/lib/wine/aarch64-windows/$f.dll"
  test -s "$dll"; file "$dll" | grep -i 'PE32'
done
printf '%s\n' 'Static checks passed; Android runtime has NOT been verified.'
