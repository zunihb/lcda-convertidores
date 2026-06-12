#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_dir"

required_files=(
  "modulos/pll/matlab/catalog/lcda_pll_rpll_discrete.m"
  "modulos/pll/matlab/catalog/lcda_pll_dsogi_fll_discrete.m"
  "modulos/pll/matlab/angle_source/lcda_make_angle_source.m"
  "modulos/pll/matlab/angle_source/lcda_eval_angle_source.m"
  "convertidores/npp-pv/matlab/common/lcda_npp_pv_make_angle_source.m"
  "convertidores/npp-pv/matlab/common/lcda_npp_pv_eval_angle_source.m"
  "convertidores/npp-pv/matlab/extensions/pll_catalog/analyze_npp_pv_pll_catalog_coupling.m"
)

for path in "${required_files[@]}"; do
  test -f "$path" || {
    echo "Missing required file: $path" >&2
    exit 1
  }
done

if find convertidores -path '*/matlab/extensions/pll_catalog/lcda_pll_*.m' -print -quit | grep -q .; then
  echo "Reusable PLL implementations must live under modulos/pll, not convertidores." >&2
  find convertidores -path '*/matlab/extensions/pll_catalog/lcda_pll_*.m' >&2
  exit 1
fi

grep -q "lcda_make_angle_source" convertidores/npp-pv/matlab/common/lcda_npp_pv_make_angle_source.m || {
  echo "NPP angle-source wrapper does not call lcda_make_angle_source." >&2
  exit 1
}

grep -q "lcda_eval_angle_source" convertidores/npp-pv/matlab/common/lcda_npp_pv_eval_angle_source.m || {
  echo "NPP angle-source wrapper does not call lcda_eval_angle_source." >&2
  exit 1
}

grep -q "modulos.*pll.*matlab.*catalog" convertidores/npp-pv/matlab/extensions/pll_catalog/analyze_npp_pv_pll_catalog_coupling.m || {
  echo "NPP PLL catalog validation does not load modulos/pll catalog." >&2
  exit 1
}

grep -q "modulos.*pll.*matlab.*catalog" convertidores/npp-pv/matlab/extensions/lcl_decoupler/analyze_npp_pv_lcl_decoupler_switched.m || {
  echo "LCL switched validation does not load modulos/pll catalog." >&2
  exit 1
}

if rg -n "extensions/pll_catalog/lcda_pll|pll_catalog/lcda_pll|matlab/extensions/pll_catalog/lcda" . \
    -g '!*.pdf' \
    -g '!tests/static/test_repo_architecture.sh'; then
  echo "Documentation or code still points to reusable PLLs in the old convertidor path." >&2
  exit 1
fi
