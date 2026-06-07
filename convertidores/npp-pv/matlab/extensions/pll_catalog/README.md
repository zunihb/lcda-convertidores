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
