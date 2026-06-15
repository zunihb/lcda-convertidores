# LCDA Convertidores

Repositorio de modelos, bancos de prueba y documentacion tecnica para
convertidores de potencia usados en el Laboratorio de Control Digital Aplicado.

El primer modulo disponible es un convertidor trifasico NPP con panel
fotovoltaico. La idea es mantener el nucleo del convertidor normal separado de
las extensiones de control, de modo que el modelo base pueda reutilizarse en
docencia, validacion interna e investigacion del laboratorio sin arrastrar
campanas pesadas ni asumir MPC como punto de partida.

## Modulos

```text
convertidores/
  npp-pv/       Convertidor NPP trifasico con panel FV.
modulos/
  pll/          PLLs y contrato angle_source reutilizables por convertidores.
```

## Filosofia del repositorio

- El nucleo de cada convertidor debe ser pequeno, reproducible y documentado.
- Los controles, filtros y estudios aplicados se agregan como modulos o
  extensiones acopladas al convertidor.
- Los PLLs viven fuera de `convertidores/`, en `modulos/pll`, porque son bloques
  reutilizables por distintas topologias mediante el contrato comun
  `pll_out`/`angle_source`.
- El MPC queda como extension futura; no forma parte del cierre actual.
- GitHub guarda codigo, documentacion, tablas livianas y figuras seleccionadas.
- Archivos `.mat`, `.fig` y campanas completas se respaldan fuera de Git y se
  registran en manifiestos.

## Primer uso

Para correr el benchmark base del NPP FV:

```matlab
cd('/ruta/a/LCDA_Convertidores/convertidores/npp-pv/chapters/ch03_modelo_promedio_nominal/matlab')
report = run_lcda_npp_pv_base_benchmark();
```

El benchmark calcula un punto de operacion, simula el modelo conmutado y genera
figuras de sanidad para revisar enlace DC, panel FV, pulsos de rama DC, potencia
instantanea y voltajes AC del convertidor.

## Tests locales

Los tests ligeros de arquitectura no requieren MATLAB:

```bash
./tests/run_static_tests.sh
```

Los tests MATLAB verifican el contrato del modulo comun `modulos/pll` y su
acople con el NPP FV:

```bash
./tests/run_matlab_tests.sh
```

El runner busca `matlab` en el `PATH` y tambien en aplicaciones macOS tipo
`/Applications/MATLAB_R2025b.app/bin/matlab`. Si se necesita fijar otra ruta:

```bash
MATLAB_BIN=/ruta/a/matlab ./tests/run_matlab_tests.sh
```

## Ruta de crecimiento

1. Convertidor NPP FV base.
2. Modelo promedio y modelo conmutado auditados.
3. Modulo de control normal con desacoplador.
4. Filtro LCL y acople al modulo comun de PLLs discretos.
5. Supervisor `abc`, filtros y estudios aplicados.
6. Extension MPC/control predictivo como etapa futura, fuera de esta entrega.

Cada etapa debe poder defenderse por separado.
