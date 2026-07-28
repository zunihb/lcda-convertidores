#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_dir"

required_files=(
  "modulos/pll/matlab/catalog/lcda_pll_rpll_discrete.m"
  "modulos/pll/matlab/catalog/lcda_pll_dsogi_fll_discrete.m"
  "modulos/pll/matlab/angle_source/lcda_make_angle_source.m"
  "modulos/pll/matlab/angle_source/lcda_eval_angle_source.m"
  "modulos/pll/pll8/matlab/src/lcda_simulate_pll8.m"
  "modulos/pll/pll8/matlab/src/pll8_promoted_parameters_v1.m"
  "modulos/pll/pll8/texas-f28335/main.c"
  "controladores/desacoplador-estatico/matlab/lcda_static_decoupler.m"
  "controladores/cascada-dc/matlab/lcda_design_dc_cascade.m"
  "convertidores/npp-pv/common/matlab/lcda_npp_pv_make_angle_source.m"
  "convertidores/npp-pv/common/matlab/lcda_npp_pv_eval_angle_source.m"
  "convertidores/npp-pv/chapters/ch13_pll_nominal/matlab/analyze_npp_pv_pll_catalog_coupling.m"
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

if find . -type f -not -path './.git/*' -size +10M -print -quit | grep -q .; then
  echo "Repository contains files larger than 10 MB:" >&2
  find . -type f -not -path './.git/*' -size +10M >&2
  exit 1
fi

if grep -RInE --exclude-dir=.git --exclude='*.md' \
    --exclude='test_repo_architecture.sh' \
    -e '/Users/[^/]+/' \
    -e 'C:/Users/' \
    -e 'C:\\Users\\' \
    modulos controladores tests; then
  echo "Reusable code contains personal absolute paths." >&2
  exit 1
fi

grep -q "lcda_make_angle_source" convertidores/npp-pv/common/matlab/lcda_npp_pv_make_angle_source.m || {
  echo "NPP angle-source wrapper does not call lcda_make_angle_source." >&2
  exit 1
}

grep -q "lcda_eval_angle_source" convertidores/npp-pv/common/matlab/lcda_npp_pv_eval_angle_source.m || {
  echo "NPP angle-source wrapper does not call lcda_eval_angle_source." >&2
  exit 1
}

grep -q "modulos.*pll.*matlab.*catalog" convertidores/npp-pv/chapters/ch13_pll_nominal/matlab/analyze_npp_pv_pll_catalog_coupling.m || {
  echo "NPP PLL catalog validation does not load modulos/pll catalog." >&2
  exit 1
}

grep -q "modulos.*pll.*matlab.*catalog" convertidores/npp-pv/chapters/ch21_desacoplador_lcl/matlab/analyze_npp_pv_lcl_decoupler_switched.m || {
  echo "LCL switched validation does not load modulos/pll catalog." >&2
  exit 1
}

if find . \
    -path './.git' -prune -o \
    -path './convertidores/npp-pv/.context' -prune -o \
    -path './tests/static/test_repo_architecture.sh' -prune -o \
    -name '*.pdf' -prune -o \
    -type f -print0 |
    xargs -0 grep -nE "extensions/pll_catalog/lcda_pll|pll_catalog/lcda_pll|matlab/extensions/pll_catalog/lcda"; then
  echo "Documentation or code still points to reusable PLLs in the old convertidor path." >&2
  exit 1
fi
