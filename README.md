# LCDA Convertidores

Repositorio de modelos, bancos de prueba y documentacion tecnica para
convertidores de potencia usados en el Laboratorio de Control Digital Aplicado.

El primer modulo disponible es un convertidor trifasico NPP con panel
fotovoltaico. La idea es mantener el nucleo del convertidor separado de las
extensiones de control, de modo que el modelo base pueda reutilizarse en
memoria, docencia e investigacion sin arrastrar campanas pesadas.

## Modulos

```text
convertidores/
  npp-pv/       Convertidor NPP trifasico con panel FV.
```

## Filosofia del repositorio

- El nucleo de cada convertidor debe ser pequeno, reproducible y documentado.
- Los controles, PLLs y estudios aplicados se agregan como extensiones.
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
3. Extension MPC/control predictivo.
4. Extension PLL y supervisor `abc`.
5. Estudios aplicados, por ejemplo corrientes desbalanceadas.

Cada etapa debe poder defenderse por separado.
