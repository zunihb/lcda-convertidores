# Resultados seleccionados

Esta carpeta guarda solo evidencia liviana para inspeccion rapida en GitHub.
No reemplaza las campanas completas ni los archivos `.mat`.

## Contenido actual

- Figura principal del convertidor base:
  `figures/base_compact_last20ms.png`.
- Figura principal del control normal con desacoplador:
  `figures/decoupler_response_075_kcrit.png`.
- `csv/base_converter_stationarity_summary.csv`: resumen numerico de la ventana
  final del benchmark base.
- `figures/base_dc_pulse_detail_last20ms.png`: detalle de pulsos DC.
- `figures/base_compact_last20ms.png`: lectura compacta FV--DC.
- `figures/base_ac_converter_voltages_last20ms.png`: voltajes AC del
  convertidor.
- `figures/decoupler_kcrit_poles.png`: barrido de `k_c` y polos para estimar
  `k_cr`.
- `figures/decoupler_response_075_kcrit.png`: respuesta con desacoplador y
  `k_c = 3/4 k_cr`.
- `figures/decoupler_response_100_kcrit.png`: respuesta con desacoplador en el
  borde critico.
- `figures/decoupler_comparison_with_without.png`: comparacion con y sin
  desacoplador.

Las figuras completas y datos crudos deben registrarse en
`artifacts/MANIFEST.md` cuando se congelen como artefactos externos.
