# Modulo comun PLL

Este modulo contiene bloques de sincronizacion reutilizables por cualquier
convertidor del repositorio LCDA. No depende del NPP FV: recibe senales medidas
en `abc` o una traza externa y entrega el contrato comun `pll_out` /
`angle_source`.

## Estructura

```text
matlab/
  angle_source/
    lcda_make_angle_source.m    Construye una fuente angular comun.
    lcda_eval_angle_source.m    Evalua theta/omega en el tiempo pedido.
  catalog/
    lcda_pll_rpll_discrete.m    RPLL discreto.
    lcda_pll_dsogi_fll_discrete.m
```

## Contrato `pll_out`

Todo PLL del catalogo debe exportar, como minimo:

- `t`: eje temporal.
- `theta_hat`: fase estimada.
- `omega_hat`: frecuencia angular estimada.
- `fhat_hz`: frecuencia estimada en Hz.
- `Ts_pll`: periodo de muestreo del PLL.
- `meta`: nombre, familia y convencion de signo.

La convencion de error del repositorio es:

```text
theta_err = theta_grid - theta_ctrl
```

## Uso desde un convertidor

El convertidor solo debe agregar al path el modulo comun y transformar la salida
del PLL en `angle_source`:

```matlab
repo_dir = '/ruta/al/repositorio/LCDA_Convertidores';
addpath(fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'catalog'));
addpath(fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'angle_source'));

pll_out = lcda_pll_rpll_discrete(t, vabc, struct( ...
    'omega_nom', 2*pi*50, ...
    'Ts_pll', 20e-6));

angle_source = lcda_make_angle_source(struct( ...
    'mode', 'pll_out', ...
    'tag', 'rpll_discrete', ...
    't', t, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid, ...
    'pll_out', pll_out));
```

El control debe usar `theta_ctrl` para transformaciones `abc/dq` y modulacion, y
`omega_ctrl` para terminos de desacoplo cruzado.

## Validacion con NPP FV

El convertidor NPP FV conserva scripts de validacion propios en:

```text
convertidores/npp-pv/matlab/extensions/pll_catalog/
convertidores/npp-pv/matlab/extensions/pll_supervisor/
```

Esas carpetas no son el catalogo reusable; son pruebas de acoplamiento del
modulo comun con el convertidor NPP FV.
