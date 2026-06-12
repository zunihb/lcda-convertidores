#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -n "${MATLAB_BIN:-}" ]]; then
  matlab_bin="$MATLAB_BIN"
elif command -v matlab >/dev/null 2>&1; then
  matlab_bin="$(command -v matlab)"
elif [[ -x /Applications/MATLAB_R2025b.app/bin/matlab ]]; then
  matlab_bin="/Applications/MATLAB_R2025b.app/bin/matlab"
else
  matlab_bin="$(find /Applications -maxdepth 3 -path '*/bin/matlab' -type f -perm -111 2>/dev/null | sort | tail -n 1 || true)"
fi

if [[ -z "${matlab_bin:-}" || ! -x "$matlab_bin" ]]; then
  echo "MATLAB executable not found. Set MATLAB_BIN=/path/to/matlab." >&2
  exit 127
fi

cd "$repo_dir"
"$matlab_bin" -batch "run('tests/run_matlab_tests.m')"
