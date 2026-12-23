#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

(
  cd B
  lake build
  lake env lean Audit.lean
  lake env lean Map.lean
  for f in ../{C,F,J}/*.lean; do
    echo "$f"
    lake env lean "$f"
  done
)
for f in {A,D,E,G,H,I,K,M,N}/*.lean; do
  echo "$f"
  lean "$f"
done
(cd L && lean -o "$work/Audit.olean" Audit.lean && LEAN_PATH="$work" lean Panel.lean)
