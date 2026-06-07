# Catalogo PLL acoplable

Esta carpeta contiene topologias livianas de PLL que exportan el mismo contrato
`pll_out` usado por el convertidor:

- `t`
- `theta_hat`
- `omega_hat`
- `meta`

El convertidor no debe depender de detalles internos de cada PLL. Solo debe
crear una fuente angular con `lcda_npp_pv_make_angle_source(..., 'pll_out', ...)`
y usar `theta_ctrl` para Park/modulacion y `omega_ctrl` para desacoplo cruzado.

Topologias iniciales, ambas discretas y con `Ts_pll = 20 us` por defecto:

- `lcda_pll_rpll_discrete.m`: RPLL con error SRF normalizado, rama
  pasa-bajos/pasa-altos y PI discreto trapezoidal.
- `lcda_pll_dsogi_fll_discrete.m`: DSOGI-FLL con SOGI en alpha/beta,
  componente de secuencia positiva, FLL interno y PI discreto trapezoidal.

Estas implementaciones son bloques de acople y comparacion inicial. No reemplazan
la validacion completa de Avance SIMU para eventos, desbalances o CIGRE.

## Cierre de esta entrega

El catalogo queda cerrado, por ahora, con dos familias discretas y una compuerta
de integracion:

- `pll_catalog_coupling_summary.csv` verifica que `RPLL` y `DSOGI-FLL` exportan
  `pll_out` con la convencion `reference_minus_estimated`.
- `lcl_pll_coupling_summary.csv` verifica el uso de esas fuentes angulares en
  el LCL con control normal cerrado. En esa compuerta nominal, `oracle` y `RPLL`
  pasan como fuentes de control listas; `DSOGI-FLL` queda acoplable, pero no se
  declara baseline cerrado porque no conserva la compuerta `stationary_core`.

DDSRF, FFDSOGI, DSOGI+RC y Perez-RWF quedan inventariados para una etapa
posterior. El control predictivo/MPC no se trabaja en este cierre.
