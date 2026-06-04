# Modulo NPP FV

Modulo base del repositorio LCDA Convertidores para un convertidor trifasico NPP con panel fotovoltaico. El foco inicial de este
paquete es el convertidor: modelo promedio, modelo conmutado, panel FV, enlace
DC partido y senales de verificacion. El control predictivo, los PLLs y los
casos de corrientes desbalanceadas se tratan como extensiones sobre esta base.

## Alcance

Este paquete busca dejar disponible un punto de partida reproducible para:

- estudiar el convertidor NPP FV en modelo promedio y conmutado;
- verificar que el conmutado reproduce pulsos de rama DC, potencia instantanea
  pulsante, voltajes del convertidor y variables FV;
- extender luego el banco hacia MPC, supervisor `abc`, PLLs y desbalances;
- documentar el modelo de forma suficientemente clara para defenderlo y
  reutilizarlo en el laboratorio.

No se versionan campanas pesadas ni archivos `.mat` grandes. GitHub debe
contener codigo, documentacion, figuras finales seleccionadas y tablas livianas.
Los artefactos completos se respaldan fuera de Git y se registran en
`artifacts/MANIFEST.md`.

## Estructura

```text
docs/
  convertidor_npp_fv.tex        Documento tecnico del modelo base.
  guia_uso_codigo.md            Guia corta para correr y defender el codigo.
matlab/
  converter/                    Nucleo NPP FV promedio/conmutado.
  extensions/
    mpc/                        Extension futura: control predictivo.
    pll_supervisor/             Extension futura: PLL y supervisor abc.
  studies/
    unbalanced_currents/        Extension futura: caso de desbalance.
results_selected/
  csv/                          Tablas livianas seleccionadas.
  figures/                      Figuras finales seleccionadas.
artifacts/
  MANIFEST.md                   Registro de archivos pesados externos.
```

## Ejecucion base

Desde MATLAB:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/converter')
report = run_lcda_npp_pv_base_benchmark();
```

La corrida genera una carpeta local `outputs/base_converter_benchmark/` con:

- resumen de estacionariedad;
- figura de ultimos ciclos;
- detalle de pulsos DC;
- figura compacta FV--DC;
- voltajes AC del convertidor.

## Criterio de aceptacion

El convertidor base se considera util para extensiones si, en la ventana final
de simulacion, se observan:

- enlace DC acotado y sin deriva relevante;
- potencia FV y potencia procesada con textura pulsante compatible con PWM;
- corrientes de rama DC pulsantes;
- voltajes AC del convertidor consistentes con los estados de conmutacion;
- variables FV dentro de rango fisico.

Si esta compuerta falla, no se debe usar el modelo para concluir sobre MPC,
PLLs o corrientes desbalanceadas.

## Relacion con la memoria

La memoria puede usar este paquete como banco de validacion funcional. La
pregunta principal de la memoria sigue siendo la sincronizacion basada en PLL:
el convertidor no reemplaza esa pregunta, sino que permite probar si la
referencia generada por el supervisor sigue siendo operacionalmente defendible
cuando se cierra el modelo NPP FV conmutado.
