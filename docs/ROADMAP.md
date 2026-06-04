# Roadmap

## Version 0.1

- Publicar el modulo `convertidores/npp-pv`.
- Mantener solo resultados seleccionados y livianos.
- Dejar documentado el modelo conmutado, estados, panel FV y enlace DC partido.

## Version 0.2

- Separar funciones internas del benchmark en archivos reutilizables.
- Agregar pruebas automaticas de sanidad numerica.
- Agregar script de reproduccion rapida sin generar `.mat` grande.

## Version 0.3

- Incorporar extension MPC sobre el convertidor base.
- Incorporar extension PLL/supervisor `abc`.
- Agregar estudio aplicado de corrientes desbalanceadas como ejemplo.

## Politica de artefactos

Los archivos pesados se mantienen fuera del repositorio. Cada campana que se
quiera conservar debe quedar registrada con fecha, ruta externa y checksum.
