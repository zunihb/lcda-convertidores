# Texas F28335 — métricas PLL8 V2

Proyecto físico aislado de la evidencia V1. Implementa el contrato
`PLL8_METRICS_V2_20260723` sin modificar los CSV históricos.

- `t_lock95`: banda conjunta de 8 grados y 0,20 Hz.
- `t_theta95`: banda angular de 1 grado.
- Ventana de permanencia: 100 ms, cobertura válida mínima 99 %, ocupación
  mínima 95 % y excursión continua máxima 20 ms.
- La implementación física usa bins temporales de 1 ms; la cuantización se
  registra en `metric_v2_resolution_us` y no se oculta.
- La cola estacionaria son los últimos 2 s. Se reportan sesgo, RMS total,
  RMS del ripple de media cero y pico a pico, con integración trapezoidal.
- Los percentiles P95 no se aproximan en línea: se obtendrán por captura
  selectiva después del ranking. No participan en `S_J`.
- El tiempo de `pll_step` conserva la instrumentación fuera de la sección
  perfilada.

Secuencia operativa: importar/compilar, smoke C0, smoke PMU, campaña C0--C14
de 210 combinaciones y campaña PMU 25F de 210 combinaciones.
