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
```

## Filosofia del repositorio

- El nucleo de cada convertidor debe ser pequeno, reproducible y documentado.
- Los controles, PLLs, filtros y estudios aplicados se agregan como modulos.
- Los PLLs quedan como extensiones acoplables mediante un contrato comun
  `pll_out`/`angle_source`.
- El MPC queda como extension futura; no forma parte del cierre actual.
- GitHub guarda codigo, documentacion, tablas livianas y figuras seleccionadas.
- Archivos `.mat`, `.fig` y campanas completas se respaldan fuera de Git y se
  registran en manifiestos.

## Primer uso

Para correr el benchmark base del NPP FV:

```matlab
cd('/ruta/a/LCDA_Convertidores/convertidores/npp-pv/matlab/converter')
report = run_lcda_npp_pv_base_benchmark();
```

El benchmark calcula un punto de operacion, simula el modelo conmutado y genera
figuras de sanidad para revisar enlace DC, panel FV, pulsos de rama DC, potencia
instantanea y voltajes AC del convertidor.

## Ruta de crecimiento

1. Convertidor NPP FV base.
2. Modelo promedio y modelo conmutado auditados.
3. Modulo de control normal con desacoplador.
4. Filtro LCL y contrato de acople para PLLs discretos.
5. Supervisor `abc`, filtros y estudios aplicados.
6. Extension MPC/control predictivo como etapa futura, fuera de esta entrega.

Cada etapa debe poder defenderse por separado.
