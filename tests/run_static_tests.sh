#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

"$repo_dir/tests/static/test_repo_architecture.sh"

echo "Static tests passed."
