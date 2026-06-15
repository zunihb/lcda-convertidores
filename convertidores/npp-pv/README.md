# Modulo NPP FV

Modulo del repositorio LCDA Convertidores para un convertidor trifasico NPP con
panel fotovoltaico. El paquete queda organizado por capitulos: cada capitulo
tiene su texto LaTeX, sus scripts MATLAB, sus CSV y sus figuras seleccionadas.

## Estructura

```text
chapters/
  ch03_modelo_promedio_nominal/
    ch03.tex
    matlab/
    csv/
    figures/
  chXX_*/
    chXX.tex
    matlab/      Scripts que producen la evidencia del capitulo.
    csv/         Tablas livianas seleccionadas.
    figures/     Figuras versionadas para manual y README.
  appendices/
common/
  matlab/        Wrappers NPP FV para el contrato angle_source/PLL.
docs/
  manual/        Archivo maestro del manual y PDF compilado.
references/
artifacts/
```

Los scripts pueden crear carpetas locales `matlab/outputs/` para salidas de
corrida completa. Esas carpetas estan ignoradas; los artefactos que se
versionan son los CSV y PNG promovidos a `chapters/chXX_*/csv` y
`chapters/chXX_*/figures`.

## Manual

El manual principal esta en:

```text
docs/manual/manual_npp_fv_lcda.tex
docs/manual/manual_npp_fv_lcda.pdf
```

Compilar desde `docs/manual/`:

```bash
latexmk -pdf -interaction=nonstopmode -halt-on-error manual_npp_fv_lcda.tex
```

El archivo maestro solo mantiene el preambulo y los `\input{...}`. El contenido
vive en `chapters/chXX_*/chXX.tex` y en `chapters/appendices/`.

## Ejecucion Rapida

Benchmark base del NPP FV:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch03_modelo_promedio_nominal/matlab')
report = run_lcda_npp_pv_base_benchmark();
```

Puntos de operacion nominales:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch03_modelo_promedio_nominal/matlab')
plot_npp_pv_operating_points
```

Filtro LCL promedio:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch16_modelo_promedio_lcl/matlab')
run_npp_pv_lcl_operating_points
```

Filtro LCL conmutado:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch18_conmutado_lcl/matlab')
run_npp_pv_lcl_switched_benchmark
```

Acople PLL comun:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch13_pll_nominal/matlab')
analyze_npp_pv_pll_catalog_coupling
```

## Mapa De Capitulos

| Capitulo | Contenido | MATLAB principal |
| --- | --- | --- |
| ch03 | Modelo promedio nominal y benchmark base | `run_lcda_npp_pv_base_benchmark.m`, `plot_npp_pv_operating_points.m` |
| ch04 | Factibilidad | `plot_npp_pv_feasibility_region.m` |
| ch05 | Enlace DC partido | `analyze_npp_pv_dc_link_balance.m` |
| ch06 | Conmutado PWM y modulacion | `analyze_npp_pv_modulation_strategy.m`, `chapter_pwm_*.m` |
| ch07 | Linealizacion y estabilidad local | `analyze_npp_pv_linearization_stability.m` |
| ch08 | Analisis MIMO nominal | `analyze_npp_pv_mimo_frequency.m` |
| ch09 | Desacoplador, integral y ganancia programada | `analyze_npp_pv_decoupler_integral.m`, `analyze_npp_pv_gain_scheduling.m` |
| ch10 | Control de estados y observador nominal | `analyze_npp_pv_state_observer.m` |
| ch11 | Energia incremental | `analyze_npp_pv_incremental_energy.m` |
| ch12 | Linealizacion exacta nominal | `analyze_npp_pv_exact_linearization.m` |
| ch13 | PLL nominal y catalogo comun | `analyze_npp_pv_srf_pll.m`, `analyze_npp_pv_pll_catalog_coupling.m` |
| ch16 | Modelo promedio LCL | `run_npp_pv_lcl_operating_points.m` |
| ch18 | Modelo conmutado LCL | `run_npp_pv_lcl_switched_benchmark.m` |
| ch20 | MIMO LCL | `analyze_npp_pv_lcl_mimo_frequency.m` |
| ch21 | Desacoplador LCL | `analyze_npp_pv_lcl_decoupler.m`, `analyze_npp_pv_lcl_decoupler_switched.m` |
| ch22 | Observador LCL | `analyze_npp_pv_state_observer_lcl.m` |
| ch24 | Linealizacion exacta LCL | `validate_lcl_exact_state_switched.m` |
| ch26 | Control integrado LCL | `compare_unified_controllers.m`, `run_unified_lcl_final_simulations.m` |
| ch29 | Validacion global | `analyze_npp_pv_operating_profiles.m` |

Los capitulos sin script propio son principalmente texto, cierre, alcance o
derivaciones analiticas.

## Tests

Desde la raiz del repositorio:

```bash
./tests/run_static_tests.sh
./tests/run_matlab_tests.sh
```

`run_matlab_tests.sh` usa `MATLAB_BIN` si esta definido; si no, busca `matlab`
en el `PATH` o instalaciones bajo `/Applications`.

## Reglas De Trabajo

- No versionar campanas pesadas, `.mat` grandes ni `.fig`; registrar esos
  artefactos en `artifacts/MANIFEST.md` si hacen falta.
- Mantener los PLL reutilizables fuera de `convertidores/`, bajo
  `modulos/pll`.
- Mantener cada script escribiendo su evidencia seleccionada en el capitulo
  correspondiente.
- No presentar extensiones locales como estabilidad global: cada capitulo
  declara su alcance y sus condiciones de uso.
